import 'package:drift/drift.dart';

/// The ledger uses explicit SQL, like the existing SQLite guard tables. It is
/// created only by the v14 migration, not repaired silently on database open.
Future<void> createInventoryLedger(
  GeneratedDatabase database, {
  required bool migrating,
}) async {
  await database.customStatement('''
CREATE TABLE inventory_movements (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 product_id TEXT NOT NULL REFERENCES catalog_products(id) ON DELETE RESTRICT,
 product_name TEXT NOT NULL,
 unit_code TEXT NOT NULL CHECK (unit_code IN ('each', 'kilogram', 'liter', 'gram', 'pound', 'ounce', 'milliliter', 'us_gallon', 'meter', 'centimeter')),
 previous_steps INTEGER NOT NULL,
 resulting_steps INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK (kind IN ('baseline', 'opening', 'adjustment', 'sale')),
 recorded_at INTEGER NOT NULL,
 device_id TEXT NOT NULL,
 product_version INTEGER NOT NULL,
 sale_id TEXT REFERENCES sale_records(id) ON DELETE RESTRICT,
 CHECK (typeof(previous_steps) = 'integer' AND typeof(resulting_steps) = 'integer'),
 CHECK (previous_steps BETWEEN 0 AND 99999 * CASE unit_code WHEN 'each' THEN 1 ELSE 1000 END),
 CHECK (resulting_steps BETWEEN 0 AND 99999 * CASE unit_code WHEN 'each' THEN 1 ELSE 1000 END),
 CHECK ((kind = 'sale' AND sale_id IS NOT NULL AND resulting_steps < previous_steps)
     OR (kind = 'adjustment' AND sale_id IS NULL AND resulting_steps != previous_steps)
     OR (kind IN ('opening', 'baseline') AND sale_id IS NULL AND previous_steps = 0))
)
''');
  await database.customStatement('''
CREATE INDEX idx_inventory_product_history ON inventory_movements (product_id, id DESC)
''');
  await database.customStatement('''
CREATE INDEX idx_inventory_kind_history ON inventory_movements (kind, id DESC)
''');
  await database.customStatement('''
CREATE UNIQUE INDEX idx_inventory_sale_product ON inventory_movements (sale_id, product_id)
WHERE sale_id IS NOT NULL
''');
  await database.customStatement('''
CREATE INDEX idx_inventory_sale_version ON inventory_movements (product_id, product_version)
WHERE kind = 'sale'
''');
  if (migrating) {
    // Physical stock includes reserved units. A reservation is not a movement.
    // The observation time is not the unknown historical acquisition date.
    await database.customStatement('''
INSERT INTO inventory_movements
 (product_id, product_name, unit_code, previous_steps, resulting_steps,
 kind, recorded_at, device_id, product_version)
 SELECT id, name, unit_code, 0, stock_steps, 'baseline',
 CAST(strftime('%s', 'now') AS INTEGER) * 1000, device_id, row_version
 FROM catalog_products ORDER BY id
''');
  }
  await database.customStatement('''
CREATE TRIGGER inventory_opening AFTER INSERT ON catalog_products
BEGIN
 INSERT INTO inventory_movements
 (product_id, product_name, unit_code, previous_steps, resulting_steps,
 kind, recorded_at, device_id, product_version)
 VALUES (NEW.id, NEW.name, NEW.unit_code, 0, NEW.stock_steps,
 'opening', NEW.updated_at, NEW.device_id, NEW.row_version);
END
''');
  // The sale writer records the exact movement immediately before the guarded
  // stock update, in the same transaction. Match its new product revision and
  // both balances to avoid logging the same movement as a manual adjustment.
  await database.customStatement('''
CREATE TRIGGER inventory_adjustment AFTER UPDATE OF stock_steps ON catalog_products
WHEN NEW.stock_steps != OLD.stock_steps AND NOT (
 NEW.row_version = OLD.row_version + 1 AND EXISTS (
 SELECT 1 FROM inventory_movements
 WHERE kind = 'sale' AND product_id = NEW.id AND product_version = NEW.row_version
 AND previous_steps = OLD.stock_steps AND resulting_steps = NEW.stock_steps
 AND unit_code = NEW.unit_code
 ))
BEGIN
 INSERT INTO inventory_movements
 (product_id, product_name, unit_code, previous_steps, resulting_steps,
 kind, recorded_at, device_id, product_version)
 VALUES (NEW.id, NEW.name, NEW.unit_code, OLD.stock_steps, NEW.stock_steps,
 'adjustment', NEW.updated_at, NEW.device_id, NEW.row_version);
END
''');
  for (final operation in ['UPDATE', 'DELETE']) {
    await database.customStatement('''
CREATE TRIGGER inventory_no_${operation.toLowerCase()} BEFORE $operation ON inventory_movements
BEGIN SELECT RAISE(ABORT, 'Inventory movements are immutable'); END
''');
  }
}
