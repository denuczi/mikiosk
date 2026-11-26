import 'package:drift/drift.dart';

/// Additive v24 schema. Purchases describe received goods, not payments.
/// Shared with staged backup migration; never rebuild the inventory ledger.
const purchaseSchemaStatements = <String>[
  '''CREATE TABLE procurement_suppliers (
 id TEXT PRIMARY KEY NOT NULL, store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 120),
 contact TEXT NOT NULL CHECK(length(contact)<=240),
 reference TEXT NOT NULL CHECK(length(reference)<=120),
 archived_at INTEGER, revision INTEGER NOT NULL CHECK(revision>=1)
)''',
  '''CREATE INDEX procurement_supplier_search ON procurement_suppliers(store_id, archived_at, name COLLATE NOCASE, id)''',
  '''CREATE TABLE procurement_receipts (
 id TEXT PRIMARY KEY NOT NULL, store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 supplier_id TEXT NOT NULL REFERENCES procurement_suppliers(id) ON DELETE RESTRICT,
 supplier_name TEXT NOT NULL, reference TEXT NOT NULL CHECK(length(reference)<=120),
 currency_code TEXT NOT NULL CHECK(length(currency_code)=3),
 fraction_digits INTEGER NOT NULL CHECK(fraction_digits BETWEEN 0 AND 3),
 total_minor INTEGER NOT NULL CHECK(typeof(total_minor)='integer' AND total_minor>=0),
 recorded_at INTEGER NOT NULL, device_id TEXT NOT NULL,
 update_cost INTEGER NOT NULL CHECK(update_cost IN (0,1))
)''',
  '''CREATE INDEX procurement_receipt_history ON procurement_receipts(store_id, recorded_at DESC, id DESC)''',
  '''CREATE INDEX procurement_receipt_supplier ON procurement_receipts(supplier_id, recorded_at DESC, id DESC)''',
  '''CREATE TABLE procurement_lines (
 receipt_id TEXT NOT NULL REFERENCES procurement_receipts(id) ON DELETE RESTRICT,
 product_id TEXT NOT NULL REFERENCES catalog_products(id) ON DELETE RESTRICT,
 movement_id INTEGER NOT NULL UNIQUE REFERENCES inventory_movements(id) ON DELETE RESTRICT,
 product_name TEXT NOT NULL, unit_code TEXT NOT NULL,
 quantity_steps INTEGER NOT NULL CHECK(typeof(quantity_steps)='integer' AND quantity_steps>0),
 unit_cost_minor INTEGER NOT NULL CHECK(typeof(unit_cost_minor)='integer' AND unit_cost_minor>=0),
 total_minor INTEGER NOT NULL CHECK(typeof(total_minor)='integer' AND total_minor>=0),
 PRIMARY KEY(receipt_id,product_id)
)''',
  '''CREATE TRIGGER procurement_receipt_supplier_guard BEFORE INSERT ON procurement_receipts
WHEN EXISTS (SELECT 1 FROM procurement_receipts r WHERE r.id=NEW.id)
 OR NOT EXISTS (SELECT 1 FROM procurement_suppliers s WHERE s.id=NEW.supplier_id AND s.store_id=NEW.store_id AND s.archived_at IS NULL AND s.name=NEW.supplier_name)
BEGIN SELECT RAISE(ABORT,'Invalid purchase supplier'); END''',
  '''CREATE TRIGGER procurement_line_movement_guard BEFORE INSERT ON procurement_lines
WHEN EXISTS (SELECT 1 FROM procurement_lines l WHERE l.movement_id=NEW.movement_id OR (l.receipt_id=NEW.receipt_id AND l.product_id=NEW.product_id))
 OR NOT EXISTS (SELECT 1 FROM inventory_movements m JOIN inventory_adjustment_details d ON d.movement_id=m.id WHERE m.id=NEW.movement_id AND m.product_id=NEW.product_id AND m.unit_code=NEW.unit_code AND m.resulting_steps-m.previous_steps=NEW.quantity_steps AND d.operation='receipt')
BEGIN SELECT RAISE(ABORT,'Invalid purchase movement'); END''',
  '''CREATE TRIGGER procurement_supplier_no_delete BEFORE DELETE ON procurement_suppliers
BEGIN SELECT RAISE(ABORT,'Archive suppliers instead'); END''',
  '''CREATE TRIGGER procurement_supplier_no_replace BEFORE INSERT ON procurement_suppliers
WHEN EXISTS (SELECT 1 FROM procurement_suppliers s WHERE s.id=NEW.id)
BEGIN SELECT RAISE(ABORT,'Supplier already exists'); END''',
  '''CREATE TRIGGER procurement_receipt_no_update BEFORE UPDATE ON procurement_receipts
BEGIN SELECT RAISE(ABORT,'Purchase receipts are immutable'); END''',
  '''CREATE TRIGGER procurement_receipt_no_delete BEFORE DELETE ON procurement_receipts
BEGIN SELECT RAISE(ABORT,'Purchase receipts are immutable'); END''',
  '''CREATE TRIGGER procurement_line_no_update BEFORE UPDATE ON procurement_lines
BEGIN SELECT RAISE(ABORT,'Purchase lines are immutable'); END''',
  '''CREATE TRIGGER procurement_line_no_delete BEFORE DELETE ON procurement_lines
BEGIN SELECT RAISE(ABORT,'Purchase lines are immutable'); END''',
];

Future<void> createPurchaseSchema(GeneratedDatabase db) async {
  for (final statement in purchaseSchemaStatements) {
    await db.customStatement(statement);
  }
}
