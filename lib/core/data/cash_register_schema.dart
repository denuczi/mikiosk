import 'package:drift/drift.dart';

import '../domain/currency_profiles.dart';

/// v19: explicit drawer sessions. Historical sales are deliberately unlinked.
Future<void> createCashRegisterSchema(GeneratedDatabase db) async {
  await db.customStatement('''
CREATE TABLE cash_sessions (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 device_id TEXT NOT NULL,
 currency_code TEXT NOT NULL,
 fraction_digits INTEGER NOT NULL CHECK(fraction_digits BETWEEN 0 AND 3),
 currency_epoch INTEGER NOT NULL CHECK(currency_epoch>=0),
 opened_at INTEGER NOT NULL,
 opening_minor INTEGER NOT NULL CHECK(typeof(opening_minor)='integer' AND opening_minor>=0),
 closed_at INTEGER,
 counted_minor INTEGER CHECK(counted_minor IS NULL OR (typeof(counted_minor)='integer' AND counted_minor>=0)),
 expected_minor INTEGER CHECK(expected_minor IS NULL OR (typeof(expected_minor)='integer' AND expected_minor>=0)),
 closing_note TEXT,
 CHECK((closed_at IS NULL AND counted_minor IS NULL AND expected_minor IS NULL AND closing_note IS NULL)
 OR (closed_at IS NOT NULL AND counted_minor IS NOT NULL AND expected_minor IS NOT NULL AND closed_at>=opened_at)),
 CHECK(closing_note IS NULL OR length(trim(closing_note)) BETWEEN 1 AND 240)
)
''');
  await db.customStatement(
    'CREATE UNIQUE INDEX cash_one_open ON cash_sessions(store_id) WHERE closed_at IS NULL',
  );
  await db.customStatement(
    'CREATE INDEX cash_sessions_history ON cash_sessions(store_id,id DESC)',
  );
  await db.customStatement('''
CREATE TABLE cash_session_sales (
 sale_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_records(id) ON DELETE RESTRICT,
 session_id INTEGER NOT NULL REFERENCES cash_sessions(id) ON DELETE RESTRICT
)
''');
  await db.customStatement(
    'CREATE INDEX cash_sales_session ON cash_session_sales(session_id,sale_id)',
  );
  await db.customStatement('''
CREATE TABLE cash_movements (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 session_id INTEGER NOT NULL REFERENCES cash_sessions(id) ON DELETE RESTRICT,
 kind TEXT NOT NULL CHECK(kind IN ('deposit','withdrawal')),
 amount_minor INTEGER NOT NULL CHECK(typeof(amount_minor)='integer' AND amount_minor>0),
 reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 240),
 recorded_at INTEGER NOT NULL
)
''');
  await db.customStatement(
    'CREATE INDEX cash_movements_history ON cash_movements(session_id,id DESC)',
  );
  // Aggregate applied cash, never tendered cash. The sale link is written in
  // the same transaction as the sale header, payments, stock and receivable.
  await db.customStatement('''
CREATE VIEW cash_session_totals AS
SELECT s.id,
 (SELECT COUNT(*) FROM cash_session_sales l WHERE l.session_id=s.id) AS sale_count,
 (SELECT COALESCE(SUM(p.applied_minor),0) FROM cash_session_sales l
 JOIN sale_payment_records p ON p.sale_id=l.sale_id WHERE l.session_id=s.id AND p.kind='cash') AS cash_sales,
 (SELECT COALESCE(SUM(p.applied_minor),0) FROM cash_session_sales l
 JOIN sale_payment_records p ON p.sale_id=l.sale_id WHERE l.session_id=s.id AND p.kind!='cash') AS noncash_sales,
 (SELECT COALESCE(SUM(r.credit_minor),0) FROM cash_session_sales l
 JOIN sale_records r ON r.id=l.sale_id WHERE l.session_id=s.id) AS credit_sales,
 (SELECT COUNT(*) FROM cash_movements m WHERE m.session_id=s.id) AS movement_count,
 (SELECT COALESCE(SUM(m.amount_minor),0) FROM cash_movements m WHERE m.session_id=s.id AND m.kind='deposit') AS deposits,
 (SELECT COALESCE(SUM(m.amount_minor),0) FROM cash_movements m WHERE m.session_id=s.id AND m.kind='withdrawal') AS withdrawals
FROM cash_sessions s
''');
  final currencies = [legacyCurrencyProfile, ...supportedCurrencyProfiles]
      .map(
        (p) => "(NEW.currency_code='${p.$1}' AND NEW.fraction_digits=${p.$2})",
      )
      .join(' OR ');
  await db.customStatement('''
CREATE TRIGGER cash_open_guard BEFORE INSERT ON cash_sessions
WHEN NEW.closed_at IS NOT NULL OR NOT ($currencies)
 OR NOT EXISTS (SELECT 1 FROM store_profiles s WHERE s.id=NEW.store_id AND s.slot='primary'
 AND s.deleted_at IS NULL AND s.device_id=NEW.device_id AND s.currency_code=NEW.currency_code)
 OR NEW.currency_epoch != (SELECT COALESCE(MAX(id),0) FROM store_currency_changes)
 OR EXISTS (SELECT 1 FROM checkout_attempt_records WHERE store_id=NEW.store_id AND state='open')
BEGIN SELECT RAISE(ABORT,'Invalid cash opening'); END
''');
  await db.customStatement('''
CREATE TRIGGER cash_close_guard BEFORE UPDATE ON cash_sessions
WHEN OLD.closed_at IS NOT NULL OR NEW.closed_at IS NULL
 OR NEW.id IS NOT OLD.id OR NEW.store_id IS NOT OLD.store_id OR NEW.device_id IS NOT OLD.device_id
 OR NEW.currency_code IS NOT OLD.currency_code OR NEW.fraction_digits IS NOT OLD.fraction_digits
 OR NEW.currency_epoch IS NOT OLD.currency_epoch OR NEW.opened_at IS NOT OLD.opened_at
 OR NEW.opening_minor IS NOT OLD.opening_minor
 OR EXISTS (SELECT 1 FROM checkout_attempt_records WHERE store_id=OLD.store_id AND state='open')
 OR NEW.expected_minor IS NOT (SELECT OLD.opening_minor+cash_sales+deposits-withdrawals FROM cash_session_totals WHERE id=OLD.id)
 OR EXISTS (SELECT 1 FROM cash_session_sales l JOIN sale_records r ON r.id=l.sale_id
 WHERE l.session_id=OLD.id AND r.total_minor!=COALESCE(r.credit_minor,0)+
 COALESCE((SELECT SUM(p.applied_minor) FROM sale_payment_records p WHERE p.sale_id=r.id),0))
 OR (NEW.counted_minor != NEW.expected_minor AND NEW.closing_note IS NULL)
BEGIN SELECT RAISE(ABORT,'Invalid cash closing'); END
''');
  await db.customStatement('''
CREATE TRIGGER cash_movement_guard BEFORE INSERT ON cash_movements
WHEN NOT EXISTS (SELECT 1 FROM cash_sessions s WHERE s.id=NEW.session_id AND s.closed_at IS NULL)
 OR EXISTS (SELECT 1 FROM checkout_attempt_records a JOIN cash_sessions s ON a.store_id=s.store_id WHERE s.id=NEW.session_id AND a.state='open')
 OR (NEW.kind='deposit' AND EXISTS (SELECT 1 FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id WHERE s.id=NEW.session_id
 AND typeof(s.opening_minor+t.cash_sales+t.noncash_sales+t.credit_sales+t.deposits+NEW.amount_minor)!='integer'))
 OR (NEW.kind='withdrawal' AND NEW.amount_minor > (SELECT s.opening_minor+t.cash_sales+t.deposits-t.withdrawals
 FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id WHERE s.id=NEW.session_id))
BEGIN SELECT RAISE(ABORT,'Invalid cash movement'); END
''');
  for (final table in ['cash_movements', 'cash_session_sales']) {
    for (final operation in ['UPDATE', 'DELETE']) {
      await db.customStatement('''
CREATE TRIGGER cash_immutable_${table}_${operation.toLowerCase()} BEFORE $operation ON $table
BEGIN SELECT RAISE(ABORT,'Cash audit is immutable'); END
''');
    }
  }
  await db.customStatement('''
CREATE TRIGGER cash_session_no_delete BEFORE DELETE ON cash_sessions
BEGIN SELECT RAISE(ABORT,'Cash session is immutable'); END
''');
  for (final table in ['sale_records', 'checkout_attempt_records']) {
    await db.customStatement('''
CREATE TRIGGER cash_required_$table BEFORE INSERT ON $table
WHEN EXISTS (SELECT 1 FROM cash_sessions WHERE store_id=NEW.store_id)
 AND NOT EXISTS (SELECT 1 FROM cash_sessions WHERE store_id=NEW.store_id AND closed_at IS NULL)
BEGIN SELECT RAISE(ABORT,'Cash session required'); END
''');
  }
  await db.customStatement('''
CREATE TRIGGER cash_link_sale AFTER INSERT ON sale_records
BEGIN
 INSERT INTO cash_session_sales(sale_id,session_id)
 SELECT NEW.id,id FROM cash_sessions WHERE store_id=NEW.store_id AND closed_at IS NULL;
END
''');
  await db.customStatement('''
CREATE TRIGGER cash_link_guard BEFORE INSERT ON cash_session_sales
WHEN NOT EXISTS (SELECT 1 FROM cash_sessions s JOIN sale_records r ON r.id=NEW.sale_id
 WHERE s.id=NEW.session_id AND s.closed_at IS NULL AND s.store_id=r.store_id
 AND s.currency_code=r.currency_code AND s.fraction_digits=r.currency_fraction_digits)
 OR EXISTS (SELECT 1 FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id JOIN sale_records r ON r.id=NEW.sale_id
 WHERE s.id=NEW.session_id AND typeof(s.opening_minor+t.cash_sales+t.noncash_sales+t.credit_sales+t.deposits+r.total_minor)!='integer')
BEGIN SELECT RAISE(ABORT,'Invalid cash sale link'); END
''');
  for (final operation in ['UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER cash_sale_immutable_${operation.toLowerCase()} BEFORE $operation ON sale_records
WHEN EXISTS (SELECT 1 FROM cash_session_sales WHERE sale_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'Linked sale is immutable'); END
''');
    await db.customStatement('''
CREATE TRIGGER cash_payment_immutable_${operation.toLowerCase()} BEFORE $operation ON sale_payment_records
WHEN EXISTS (SELECT 1 FROM cash_session_sales WHERE sale_id=OLD.sale_id)
${operation == 'UPDATE' ? 'OR EXISTS (SELECT 1 FROM cash_session_sales WHERE sale_id=NEW.sale_id)' : ''}
BEGIN SELECT RAISE(ABORT,'Linked payment is immutable'); END
''');
  }
  await db.customStatement('''
CREATE TRIGGER cash_payment_guard BEFORE INSERT ON sale_payment_records
WHEN EXISTS (SELECT 1 FROM cash_session_sales l JOIN cash_sessions s ON s.id=l.session_id
 WHERE l.sale_id=NEW.sale_id AND (s.closed_at IS NOT NULL OR NEW.applied_minor<=0
 OR NEW.received_minor<NEW.applied_minor OR NEW.change_minor!=NEW.received_minor-NEW.applied_minor
 OR (NEW.kind!='cash' AND NEW.change_minor!=0)
 OR NEW.kind NOT IN ('cash','debitCard','creditCard','bankTransfer','digitalWallet','other')
 OR NEW.applied_minor > (SELECT r.total_minor-COALESCE(r.credit_minor,0)-COALESCE((SELECT SUM(p.applied_minor) FROM sale_payment_records p WHERE p.sale_id=r.id),0) FROM sale_records r WHERE r.id=NEW.sale_id)))
BEGIN SELECT RAISE(ABORT,'Invalid cash session payment'); END
''');
  await db.customStatement('''
CREATE TRIGGER cash_currency_guard BEFORE UPDATE OF currency_code ON store_profiles
WHEN NEW.currency_code IS NOT OLD.currency_code
 AND EXISTS (SELECT 1 FROM cash_sessions WHERE store_id=OLD.id AND closed_at IS NULL)
BEGIN SELECT RAISE(ABORT,'Close cash session before changing currency'); END
''');
  for (final operation in ['INSERT', 'UPDATE']) {
    await db.customStatement('''
CREATE TRIGGER cash_currency_revision_${operation.toLowerCase()} AFTER $operation ON cash_sessions
BEGIN UPDATE currency_plan_revision SET revision=revision+1 WHERE slot=1; END
''');
  }
}
