import 'package:drift/drift.dart';

/// v22: append-only compensation of paid sales. Children are staged before
/// the header using deferred foreign keys; inserting the header seals them.
Future<void> createSaleReturnSchema(GeneratedDatabase db) async {
  await db.customStatement('''
CREATE TABLE sale_returns (
 id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
 sale_id TEXT NOT NULL REFERENCES sale_records(id) ON DELETE RESTRICT,
 kind TEXT NOT NULL CHECK(kind IN ('refund','cancellation')),
 recorded_at INTEGER NOT NULL,
 device_id TEXT NOT NULL,
 currency_epoch INTEGER NOT NULL CHECK(currency_epoch>=0),
 total_minor INTEGER NOT NULL CHECK(typeof(total_minor)='integer' AND total_minor>=0),
 reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 240),
 request_signature TEXT NOT NULL,
 cash_session_id INTEGER REFERENCES cash_sessions(id) ON DELETE RESTRICT
)
''');
  await db.customStatement(
    'CREATE INDEX sale_returns_history ON sale_returns(sale_id,recorded_at DESC,id DESC)',
  );
  await db.customStatement('''
CREATE TABLE sale_return_lines (
 return_id TEXT NOT NULL REFERENCES sale_returns(id) DEFERRABLE INITIALLY DEFERRED,
 sale_id TEXT NOT NULL,
 position INTEGER NOT NULL,
 quantity INTEGER NOT NULL CHECK(typeof(quantity)='integer' AND quantity>0),
 restock_steps INTEGER NOT NULL CHECK(typeof(restock_steps)='integer' AND restock_steps BETWEEN 0 AND quantity),
 net_minor INTEGER NOT NULL CHECK(typeof(net_minor)='integer' AND net_minor>=0),
 tax_minor INTEGER NOT NULL CHECK(typeof(tax_minor)='integer' AND tax_minor>=0),
 recovered_cost_minor INTEGER CHECK(recovered_cost_minor IS NULL OR (typeof(recovered_cost_minor)='integer' AND recovered_cost_minor>=0)),
 PRIMARY KEY(return_id,position),
 FOREIGN KEY(sale_id,position) REFERENCES sale_line_records(sale_id,position) ON DELETE RESTRICT
)
''');
  await db.customStatement(
    'CREATE INDEX sale_return_line_source ON sale_return_lines(sale_id,position)',
  );
  await db.customStatement('''
CREATE TABLE sale_return_payments (
 return_id TEXT NOT NULL REFERENCES sale_returns(id) DEFERRABLE INITIALLY DEFERRED,
 sale_id TEXT NOT NULL,
 position INTEGER NOT NULL,
 amount_minor INTEGER NOT NULL CHECK(typeof(amount_minor)='integer' AND amount_minor>0),
 PRIMARY KEY(return_id,position),
 FOREIGN KEY(sale_id,position) REFERENCES sale_payment_records(sale_id,position) ON DELETE RESTRICT
)
''');
  await db.customStatement(
    'CREATE INDEX sale_return_payment_source ON sale_return_payments(sale_id,position)',
  );
  await db.customStatement('''
CREATE TABLE sale_return_cash_links (
 return_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_returns(id) ON DELETE RESTRICT,
 movement_id INTEGER NOT NULL UNIQUE REFERENCES cash_movements(id) ON DELETE RESTRICT
)
''');
  await db.customStatement('''
CREATE TABLE sale_return_stock_links (
 return_id TEXT NOT NULL,
 position INTEGER NOT NULL,
 movement_id INTEGER NOT NULL UNIQUE REFERENCES inventory_movements(id) ON DELETE RESTRICT,
 PRIMARY KEY(return_id,position),
 FOREIGN KEY(return_id,position) REFERENCES sale_return_lines(return_id,position) ON DELETE RESTRICT
)
''');
  for (final table in ['sale_return_lines', 'sale_return_payments']) {
    await db.customStatement('''
CREATE TRIGGER return_seal_$table BEFORE INSERT ON $table
WHEN EXISTS (SELECT 1 FROM sale_returns WHERE id=NEW.return_id)
 OR EXISTS (SELECT 1 FROM $table WHERE return_id=NEW.return_id AND position=NEW.position)
BEGIN SELECT RAISE(ABORT,'Return is sealed'); END
''');
  }
  for (final table in [
    'sale_returns',
    'sale_return_lines',
    'sale_return_payments',
    'sale_return_cash_links',
    'sale_return_stock_links',
  ]) {
    for (final operation in ['UPDATE', 'DELETE']) {
      await db.customStatement('''
CREATE TRIGGER return_immutable_${table}_${operation.toLowerCase()} BEFORE $operation ON $table
BEGIN SELECT RAISE(ABORT,'Return audit is immutable'); END
''');
    }
  }
  await db.customStatement('''
CREATE TABLE sale_return_attempts (
 id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
 store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 sale_id TEXT NOT NULL REFERENCES sale_records(id) ON DELETE RESTRICT,
 kind TEXT NOT NULL CHECK(kind IN ('refund','cancellation')),
 selections TEXT NOT NULL CHECK(json_valid(selections)),
 signature TEXT NOT NULL,
 reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 240),
 prepared_at INTEGER NOT NULL,
 state TEXT NOT NULL CHECK(state IN ('open','completed','abandoned')),
 confirmed INTEGER NOT NULL CHECK(confirmed IN (0,1)),
 CHECK(state!='completed' OR confirmed=1), CHECK(state!='abandoned' OR confirmed=0)
)
''');
  await db.customStatement(
    "CREATE UNIQUE INDEX sale_return_one_pending ON sale_return_attempts(store_id) WHERE state='open'",
  );
  await db.customStatement('''
CREATE TRIGGER return_attempt_insert_guard BEFORE INSERT ON sale_return_attempts
WHEN NEW.state!='open' OR NEW.confirmed!=0 OR EXISTS(SELECT 1 FROM sale_return_attempts WHERE id=NEW.id OR (store_id=NEW.store_id AND state='open'))
 OR EXISTS(SELECT 1 FROM checkout_attempt_records WHERE store_id=NEW.store_id AND state='open')
 OR NOT EXISTS(SELECT 1 FROM sale_records WHERE id=NEW.sale_id AND store_id=NEW.store_id AND COALESCE(credit_minor,0)=0)
BEGIN SELECT RAISE(ABORT,'Invalid pending return'); END
''');
  await db.customStatement('''
CREATE TRIGGER return_attempt_update_guard BEFORE UPDATE ON sale_return_attempts
WHEN OLD.state!='open' OR NEW.id IS NOT OLD.id OR NEW.store_id IS NOT OLD.store_id OR NEW.sale_id IS NOT OLD.sale_id
 OR NEW.kind IS NOT OLD.kind OR NEW.selections IS NOT OLD.selections OR NEW.signature IS NOT OLD.signature OR NEW.reason IS NOT OLD.reason OR NEW.prepared_at IS NOT OLD.prepared_at
 OR NOT ((NEW.state='open' AND OLD.confirmed=0 AND NEW.confirmed=1)
 OR (NEW.state='abandoned' AND OLD.confirmed=0 AND NEW.confirmed=0)
 OR (NEW.state='completed' AND OLD.confirmed=1 AND NEW.confirmed=1 AND EXISTS(SELECT 1 FROM sale_returns WHERE id=NEW.id)))
BEGIN SELECT RAISE(ABORT,'Invalid pending return transition'); END
''');
  await db.customStatement('''
CREATE TRIGGER return_attempt_no_delete BEFORE DELETE ON sale_return_attempts
BEGIN SELECT RAISE(ABORT,'Return attempt is immutable'); END
''');
  // The pending operation survives restart. The source sale, drawer, monetary
  // configuration and physical stock cannot change before it is resolved.
  const pending =
      "EXISTS(SELECT 1 FROM sale_return_attempts a WHERE a.state='open' AND NOT EXISTS(SELECT 1 FROM sale_returns r WHERE r.id=a.id))";
  for (final (table, operation, condition) in [
    ('checkout_attempt_records', 'INSERT', '1'),
    ('sale_records', 'INSERT', '1'),
    ('cash_sessions', 'INSERT', '1'),
    ('cash_sessions', 'UPDATE', '1'),
    ('cash_movements', 'INSERT', '1'),
    ('store_profiles', 'UPDATE', 'NEW.currency_code IS NOT OLD.currency_code'),
    ('store_currency_changes', 'INSERT', '1'),
    (
      'catalog_products',
      'UPDATE',
      'NEW.stock_steps IS NOT OLD.stock_steps OR NEW.unit_code IS NOT OLD.unit_code OR NEW.deleted_at IS NOT OLD.deleted_at',
    ),
    ('catalog_products', 'DELETE', '1'),
  ]) {
    await db.customStatement('''
CREATE TRIGGER return_pending_${table}_${operation.toLowerCase()} BEFORE $operation ON $table
WHEN $pending AND ($condition)
BEGIN SELECT RAISE(ABORT,'Resolve pending return'); END
''');
  }
  // All financial and stock checks run again at the transaction boundary.
  await db.customStatement('''
CREATE TRIGGER return_header_guard BEFORE INSERT ON sale_returns
WHEN EXISTS (SELECT 1 FROM sale_returns WHERE id=NEW.id)
 OR NOT EXISTS(SELECT 1 FROM sale_return_attempts a WHERE a.id=NEW.id AND a.sale_id=NEW.sale_id AND a.kind=NEW.kind AND a.signature=NEW.request_signature AND a.reason=NEW.reason AND a.state='open' AND a.confirmed=1 AND NEW.recorded_at>=a.prepared_at)
 OR NEW.currency_epoch!=(SELECT COALESCE(MAX(id),0) FROM store_currency_changes)
 OR NOT EXISTS (SELECT 1 FROM sale_records r JOIN store_profiles s ON s.id=r.store_id
   WHERE r.id=NEW.sale_id AND COALESCE(r.credit_minor,0)=0 AND NEW.recorded_at>=r.finalized_at
   AND s.slot='primary' AND s.deleted_at IS NULL AND s.device_id=NEW.device_id)
 OR EXISTS (SELECT 1 FROM checkout_attempt_records a JOIN sale_records r ON r.store_id=a.store_id
   WHERE r.id=NEW.sale_id AND a.state='open')
 OR NOT EXISTS (SELECT 1 FROM sale_return_lines WHERE return_id=NEW.id)
 OR EXISTS (SELECT 1 FROM sale_return_lines l WHERE l.return_id=NEW.id AND l.sale_id!=NEW.sale_id)
 OR EXISTS (SELECT 1 FROM sale_return_payments p WHERE p.return_id=NEW.id AND p.sale_id!=NEW.sale_id)
 OR NEW.total_minor > (SELECT total_minor-COALESCE((SELECT SUM(total_minor) FROM sale_returns WHERE sale_id=NEW.sale_id),0) FROM sale_records WHERE id=NEW.sale_id)
 OR NEW.total_minor IS NOT (SELECT SUM(net_minor+tax_minor) FROM sale_return_lines WHERE return_id=NEW.id)
 OR NEW.total_minor IS NOT (SELECT COALESCE(SUM(amount_minor),0) FROM sale_return_payments WHERE return_id=NEW.id)
 OR EXISTS (SELECT 1 FROM sale_return_lines l JOIN sale_line_records o ON o.sale_id=l.sale_id AND o.position=l.position
   WHERE l.return_id=NEW.id AND (
    l.quantity > o.quantity-(SELECT COALESCE(SUM(p.quantity),0) FROM sale_return_lines p JOIN sale_returns r ON r.id=p.return_id WHERE p.sale_id=l.sale_id AND p.position=l.position)
    OR l.net_minor > o.total_minor-o.tax_minor-(SELECT COALESCE(SUM(p.net_minor),0) FROM sale_return_lines p JOIN sale_returns r ON r.id=p.return_id WHERE p.sale_id=l.sale_id AND p.position=l.position)
    OR l.tax_minor > o.tax_minor-(SELECT COALESCE(SUM(p.tax_minor),0) FROM sale_return_lines p JOIN sale_returns r ON r.id=p.return_id WHERE p.sale_id=l.sale_id AND p.position=l.position)
    OR (l.quantity=o.quantity-(SELECT COALESCE(SUM(p.quantity),0) FROM sale_return_lines p JOIN sale_returns r ON r.id=p.return_id WHERE p.sale_id=l.sale_id AND p.position=l.position)
      AND (l.net_minor!=o.total_minor-o.tax_minor-(SELECT COALESCE(SUM(p.net_minor),0) FROM sale_return_lines p JOIN sale_returns r ON r.id=p.return_id WHERE p.sale_id=l.sale_id AND p.position=l.position)
      OR l.tax_minor!=o.tax_minor-(SELECT COALESCE(SUM(p.tax_minor),0) FROM sale_return_lines p JOIN sale_returns r ON r.id=p.return_id WHERE p.sale_id=l.sale_id AND p.position=l.position)))
    OR (l.restock_steps=0 AND l.recovered_cost_minor IS NOT 0)
    OR (l.restock_steps>0 AND o.unit_cost_minor IS NULL AND l.recovered_cost_minor IS NOT NULL)
    OR (l.restock_steps>0 AND NOT EXISTS (SELECT 1 FROM catalog_products c WHERE c.id=o.product_id AND c.deleted_at IS NULL
      AND c.unit_code=o.unit_code AND c.stock_steps<=99999*CASE c.unit_code WHEN 'each' THEN 1 ELSE 1000 END-l.restock_steps))))
 OR EXISTS (SELECT 1 FROM sale_return_payments p JOIN sale_payment_records o ON o.sale_id=p.sale_id AND o.position=p.position
   WHERE p.return_id=NEW.id AND p.amount_minor>o.applied_minor-(SELECT COALESCE(SUM(x.amount_minor),0) FROM sale_return_payments x JOIN sale_returns r ON r.id=x.return_id WHERE x.sale_id=p.sale_id AND x.position=p.position))
 OR (NEW.kind='cancellation' AND (EXISTS(SELECT 1 FROM sale_returns WHERE sale_id=NEW.sale_id)
   OR EXISTS (SELECT 1 FROM sale_line_records o WHERE o.sale_id=NEW.sale_id AND NOT EXISTS
      (SELECT 1 FROM sale_return_lines l WHERE l.return_id=NEW.id AND l.position=o.position AND l.quantity=o.quantity))))
 OR ((NEW.cash_session_id IS NOT NULL) != EXISTS (SELECT 1 FROM sale_return_payments p JOIN sale_payment_records o ON o.sale_id=p.sale_id AND o.position=p.position WHERE p.return_id=NEW.id AND o.kind='cash'))
 OR (NEW.cash_session_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM cash_sessions c JOIN sale_records r ON r.id=NEW.sale_id
   WHERE c.id=NEW.cash_session_id AND c.store_id=r.store_id AND c.closed_at IS NULL AND c.currency_code=r.currency_code
   AND c.fraction_digits=r.currency_fraction_digits AND c.currency_epoch=NEW.currency_epoch AND NEW.recorded_at>=c.opened_at))
BEGIN SELECT RAISE(ABORT,'Invalid sale return'); END
''');
  // Restore only sellable stock selected by the merchant. The existing stock
  // trigger writes the movement; we attach an immutable return link and reason.
  await db.customStatement('''
CREATE TRIGGER return_apply_stock AFTER INSERT ON sale_returns
BEGIN
 UPDATE catalog_products SET stock_steps=stock_steps+(SELECT l.restock_steps FROM sale_return_lines l JOIN sale_line_records o ON o.sale_id=l.sale_id AND o.position=l.position WHERE l.return_id=NEW.id AND o.product_id=catalog_products.id),
 row_version=row_version+1,updated_at=NEW.recorded_at,device_id=NEW.device_id
 WHERE id IN (SELECT o.product_id FROM sale_return_lines l JOIN sale_line_records o ON o.sale_id=l.sale_id AND o.position=l.position WHERE l.return_id=NEW.id AND l.restock_steps>0);
 INSERT INTO sale_return_stock_links(return_id,position,movement_id)
 SELECT NEW.id,l.position,m.id FROM sale_return_lines l JOIN sale_line_records o ON o.sale_id=l.sale_id AND o.position=l.position
 JOIN catalog_products c ON c.id=o.product_id JOIN inventory_movements m ON m.product_id=c.id AND m.product_version=c.row_version
 AND m.kind='adjustment' AND m.resulting_steps=c.stock_steps AND m.resulting_steps-m.previous_steps=l.restock_steps
 WHERE l.return_id=NEW.id AND l.restock_steps>0;
 INSERT INTO inventory_adjustment_details(movement_id,operation,reason)
 SELECT movement_id,'adjustment',NEW.reason FROM sale_return_stock_links WHERE return_id=NEW.id;
 SELECT CASE WHEN (SELECT COUNT(*) FROM sale_return_stock_links WHERE return_id=NEW.id)!=(SELECT COUNT(*) FROM sale_return_lines WHERE return_id=NEW.id AND restock_steps>0)
 THEN RAISE(ABORT,'Missing return stock movement') END;
END
''');
  await db.customStatement('''
CREATE TRIGGER return_apply_cash AFTER INSERT ON sale_returns
WHEN NEW.cash_session_id IS NOT NULL
BEGIN
 INSERT INTO cash_movements(session_id,kind,amount_minor,reason,recorded_at)
 SELECT NEW.cash_session_id,'withdrawal',SUM(p.amount_minor),NEW.reason,NEW.recorded_at FROM sale_return_payments p
 JOIN sale_payment_records o ON o.sale_id=p.sale_id AND o.position=p.position WHERE p.return_id=NEW.id AND o.kind='cash';
 INSERT INTO sale_return_cash_links(return_id,movement_id) VALUES(NEW.id,last_insert_rowid());
END
''');
  // Protect original snapshots once referenced, including pre-cash sales.
  for (final table in [
    'sale_records',
    'sale_line_records',
    'sale_payment_records',
  ]) {
    final key = table == 'sale_records' ? 'id' : 'sale_id';
    for (final operation in ['INSERT', 'UPDATE', 'DELETE']) {
      final guard = switch (operation) {
        'INSERT' => 'sale_id=NEW.$key',
        'UPDATE' => 'sale_id=OLD.$key OR sale_id=NEW.$key',
        _ => 'sale_id=OLD.$key',
      };
      await db.customStatement('''
CREATE TRIGGER return_source_${table}_${operation.toLowerCase()} BEFORE $operation ON $table
WHEN EXISTS (SELECT 1 FROM sale_returns WHERE $guard) OR EXISTS(SELECT 1 FROM sale_return_attempts WHERE state='open' AND ($guard))
BEGIN SELECT RAISE(ABORT,'Referenced sale is immutable'); END
''');
    }
  }
  await db.customStatement('''
CREATE TRIGGER return_cash_link_guard BEFORE INSERT ON sale_return_cash_links
WHEN EXISTS(SELECT 1 FROM sale_return_cash_links WHERE return_id=NEW.return_id OR movement_id=NEW.movement_id)
 OR NOT EXISTS(SELECT 1 FROM sale_returns r JOIN cash_movements m ON m.id=NEW.movement_id WHERE r.id=NEW.return_id
 AND m.session_id=r.cash_session_id AND m.kind='withdrawal' AND m.recorded_at=r.recorded_at AND m.reason=r.reason
 AND m.amount_minor=(SELECT SUM(p.amount_minor) FROM sale_return_payments p JOIN sale_payment_records o ON o.sale_id=p.sale_id AND o.position=p.position WHERE p.return_id=r.id AND o.kind='cash'))
 OR EXISTS(SELECT 1 FROM expense_cash_links WHERE movement_id=NEW.movement_id)
BEGIN SELECT RAISE(ABORT,'Invalid return cash link'); END
''');
  await db.customStatement('''
CREATE TRIGGER return_stock_link_guard BEFORE INSERT ON sale_return_stock_links
WHEN EXISTS(SELECT 1 FROM sale_return_stock_links WHERE (return_id=NEW.return_id AND position=NEW.position) OR movement_id=NEW.movement_id)
 OR NOT EXISTS(SELECT 1 FROM sale_returns r JOIN sale_return_lines l ON l.return_id=r.id JOIN sale_line_records o ON o.sale_id=l.sale_id AND o.position=l.position JOIN inventory_movements m ON m.id=NEW.movement_id
 WHERE r.id=NEW.return_id AND l.position=NEW.position AND l.restock_steps>0 AND m.product_id=o.product_id AND m.unit_code=o.unit_code AND m.kind='adjustment' AND m.recorded_at=r.recorded_at AND m.resulting_steps-m.previous_steps=l.restock_steps)
BEGIN SELECT RAISE(ABORT,'Invalid return stock link'); END
''');
  await db.customStatement('''
CREATE TRIGGER return_expense_link_guard BEFORE INSERT ON expense_cash_links
WHEN EXISTS(SELECT 1 FROM sale_return_cash_links WHERE movement_id=NEW.movement_id)
BEGIN SELECT RAISE(ABORT,'Cash movement already belongs to a sale return'); END
''');
  await db.customStatement('''
CREATE TRIGGER return_inventory_no_replace BEFORE INSERT ON inventory_movements
WHEN EXISTS(SELECT 1 FROM sale_return_stock_links WHERE movement_id=NEW.id)
BEGIN SELECT RAISE(ABORT,'Return stock movement is immutable'); END
''');
}
