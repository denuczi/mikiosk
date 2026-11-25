import 'package:drift/drift.dart';

import '../domain/currency_profiles.dart';

/// v20: append-only paid expenses and compensating reversals. A cash expense
/// and its drawer movement are created by one SQLite statement.
Future<void> createExpenseSchema(GeneratedDatabase db) async {
  await db.customStatement('''
CREATE TABLE expense_categories (
 id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id>0),
 store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 80),
 name_key TEXT NOT NULL CHECK(length(name_key)>0),
 archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)),
 UNIQUE(store_id,name_key)
)
''');
  await db.customStatement('''
CREATE TABLE expense_records (
 seq INTEGER PRIMARY KEY AUTOINCREMENT CHECK(seq>0),
 id TEXT NOT NULL UNIQUE CHECK(length(id)=36),
 store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 device_id TEXT NOT NULL,
 category_id INTEGER NOT NULL REFERENCES expense_categories(id) ON DELETE RESTRICT,
 description TEXT NOT NULL CHECK(length(trim(description)) BETWEEN 1 AND 240),
 reference TEXT CHECK(reference IS NULL OR length(trim(reference)) BETWEEN 1 AND 120),
 amount_minor INTEGER NOT NULL CHECK(typeof(amount_minor)='integer' AND amount_minor>0),
 currency_code TEXT NOT NULL,
 fraction_digits INTEGER NOT NULL CHECK(fraction_digits BETWEEN 0 AND 3),
 currency_epoch INTEGER NOT NULL CHECK(typeof(currency_epoch)='integer' AND currency_epoch>=0),
 payment_kind TEXT NOT NULL CHECK(payment_kind IN ('cash','debitCard','creditCard','bankTransfer','digitalWallet','other')),
 recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0),
 reversal_of TEXT UNIQUE REFERENCES expense_records(id) ON DELETE RESTRICT,
 cash_session_id INTEGER REFERENCES cash_sessions(id) ON DELETE RESTRICT,
 CHECK((payment_kind='cash')=(cash_session_id IS NOT NULL)),
 CHECK(reversal_of IS NULL OR reversal_of!=id)
)
''');
  await db.customStatement(
    'CREATE INDEX expense_history ON expense_records(store_id,seq DESC)',
  );
  await db.customStatement(
    'CREATE INDEX expense_category_history ON expense_records(store_id,category_id,seq DESC)',
  );
  await db.customStatement(
    'CREATE INDEX expense_payment_history ON expense_records(store_id,payment_kind,seq DESC)',
  );
  await db.customStatement(
    'CREATE INDEX expense_reporting ON expense_records(store_id,currency_code,fraction_digits,recorded_at,seq)',
  );
  await db.customStatement('''
CREATE TABLE expense_cash_links (
 expense_id TEXT PRIMARY KEY NOT NULL REFERENCES expense_records(id) ON DELETE RESTRICT,
 movement_id INTEGER NOT NULL UNIQUE REFERENCES cash_movements(id) ON DELETE RESTRICT
)
''');
  await db.customStatement('''
CREATE TRIGGER expense_category_insert_guard BEFORE INSERT ON expense_categories
WHEN NEW.archived!=0 OR EXISTS (SELECT 1 FROM expense_categories WHERE id=NEW.id OR (store_id=NEW.store_id AND name_key=NEW.name_key)) OR NOT EXISTS (SELECT 1 FROM store_profiles s WHERE s.id=NEW.store_id AND s.slot='primary' AND s.deleted_at IS NULL)
 OR (SELECT COUNT(*) FROM expense_categories WHERE store_id=NEW.store_id)>=200
BEGIN SELECT RAISE(ABORT,'Invalid expense category'); END
''');
  await db.customStatement('''
CREATE TRIGGER expense_category_update_guard BEFORE UPDATE ON expense_categories
WHEN NEW.id IS NOT OLD.id OR NEW.store_id IS NOT OLD.store_id OR NEW.name IS NOT OLD.name OR NEW.name_key IS NOT OLD.name_key
BEGIN SELECT RAISE(ABORT,'Expense category identity is immutable'); END
''');
  await db.customStatement('''
CREATE TRIGGER expense_category_no_delete BEFORE DELETE ON expense_categories
BEGIN SELECT RAISE(ABORT,'Archive expense categories instead'); END
''');
  final currencies = [legacyCurrencyProfile, ...supportedCurrencyProfiles]
      .map(
        (p) => "(NEW.currency_code='${p.$1}' AND NEW.fraction_digits=${p.$2})",
      )
      .join(' OR ');
  await db.customStatement('''
CREATE TRIGGER expense_insert_guard BEFORE INSERT ON expense_records
WHEN EXISTS (SELECT 1 FROM expense_records WHERE id=NEW.id OR seq=NEW.seq OR (NEW.reversal_of IS NOT NULL AND reversal_of=NEW.reversal_of))
 OR NOT ($currencies)
 OR NEW.currency_epoch != (SELECT COALESCE(MAX(id),0) FROM store_currency_changes)
 OR NOT EXISTS (SELECT 1 FROM store_profiles s WHERE s.id=NEW.store_id AND s.slot='primary' AND s.deleted_at IS NULL AND s.device_id=NEW.device_id
 AND (NEW.reversal_of IS NOT NULL AND NEW.payment_kind!='cash' OR s.currency_code=NEW.currency_code))
 OR NOT EXISTS (SELECT 1 FROM expense_categories c WHERE c.id=NEW.category_id AND c.store_id=NEW.store_id AND (NEW.reversal_of IS NOT NULL OR c.archived=0))
 OR (NEW.reversal_of IS NOT NULL AND NOT EXISTS (SELECT 1 FROM expense_records e WHERE e.id=NEW.reversal_of AND e.store_id=NEW.store_id
 AND e.reversal_of IS NULL AND e.category_id=NEW.category_id AND e.amount_minor=NEW.amount_minor
 AND e.currency_code=NEW.currency_code AND e.fraction_digits=NEW.fraction_digits AND e.payment_kind=NEW.payment_kind AND NEW.recorded_at>=e.recorded_at))
 OR (NEW.payment_kind='cash' AND NOT EXISTS (SELECT 1 FROM cash_sessions s WHERE s.id=NEW.cash_session_id AND s.store_id=NEW.store_id
 AND s.closed_at IS NULL AND NEW.recorded_at>=s.opened_at AND s.currency_code=NEW.currency_code AND s.fraction_digits=NEW.fraction_digits AND s.currency_epoch=NEW.currency_epoch))
BEGIN SELECT RAISE(ABORT,'Invalid expense record'); END
''');
  // The existing drawer guard also checks pending checkout, available cash,
  // capacity and closed sessions. An aborted movement aborts the expense.
  await db.customStatement('''
CREATE TRIGGER expense_apply_cash AFTER INSERT ON expense_records
WHEN NEW.payment_kind='cash'
BEGIN
 INSERT INTO cash_movements(session_id,kind,amount_minor,reason,recorded_at)
 VALUES(NEW.cash_session_id,CASE WHEN NEW.reversal_of IS NULL THEN 'withdrawal' ELSE 'deposit' END,NEW.amount_minor,NEW.description,NEW.recorded_at);
 INSERT INTO expense_cash_links(expense_id,movement_id) VALUES(NEW.id,last_insert_rowid());
END
''');
  await db.customStatement('''
CREATE TRIGGER expense_cash_link_guard BEFORE INSERT ON expense_cash_links
WHEN EXISTS (SELECT 1 FROM expense_cash_links WHERE expense_id=NEW.expense_id OR movement_id=NEW.movement_id)
 OR NOT EXISTS (SELECT 1 FROM expense_records e JOIN cash_movements m ON m.id=NEW.movement_id
 WHERE e.id=NEW.expense_id AND e.payment_kind='cash' AND m.session_id=e.cash_session_id
 AND m.amount_minor=e.amount_minor AND m.reason=e.description AND m.recorded_at=e.recorded_at
 AND m.kind=CASE WHEN e.reversal_of IS NULL THEN 'withdrawal' ELSE 'deposit' END)
BEGIN SELECT RAISE(ABORT,'Invalid expense movement link'); END
''');
  // REPLACE can bypass delete triggers when recursive_triggers is off.
  // Preserve the source drawer rows on which the expense audit depends.
  await db.customStatement('''
CREATE TRIGGER expense_cash_movement_no_replace BEFORE INSERT ON cash_movements
WHEN EXISTS (SELECT 1 FROM cash_movements WHERE id=NEW.id)
BEGIN SELECT RAISE(ABORT,'Cash movement is immutable'); END
''');
  await db.customStatement('''
CREATE TRIGGER expense_cash_session_no_replace BEFORE INSERT ON cash_sessions
WHEN EXISTS (SELECT 1 FROM cash_sessions WHERE id=NEW.id OR (store_id=NEW.store_id AND closed_at IS NULL))
BEGIN SELECT RAISE(ABORT,'Cash session already exists'); END
''');
  for (final table in ['expense_records', 'expense_cash_links']) {
    for (final operation in ['UPDATE', 'DELETE']) {
      await db.customStatement('''
CREATE TRIGGER expense_immutable_${table}_${operation.toLowerCase()} BEFORE $operation ON $table
BEGIN SELECT RAISE(ABORT,'Expense audit is immutable'); END
''');
    }
  }
}
