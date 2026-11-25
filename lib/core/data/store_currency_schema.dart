import 'package:drift/drift.dart';

/// Immutable currency transition audit and currency metadata for account entries.
Future<void> createStoreCurrencySchema(GeneratedDatabase db) async {
  await db.customStatement('''
CREATE TABLE store_currency_changes (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 store_id TEXT NOT NULL REFERENCES store_profiles(id) ON DELETE RESTRICT,
 source_code TEXT NOT NULL CHECK(length(source_code)=3),
 source_digits INTEGER NOT NULL CHECK(source_digits BETWEEN 0 AND 3),
 target_code TEXT NOT NULL CHECK(length(target_code)=3),
 target_digits INTEGER NOT NULL CHECK(target_digits BETWEEN 0 AND 3),
 rate TEXT NOT NULL,
 products INTEGER NOT NULL CHECK(products >= 0),
 promotions INTEGER NOT NULL CHECK(promotions >= 0),
 customers INTEGER NOT NULL CHECK(customers >= 0),
 recorded_at INTEGER NOT NULL,
 device_id TEXT NOT NULL
)
''');
  await db.customStatement('''
CREATE TABLE customer_entry_currencies (
 entry_id TEXT NOT NULL PRIMARY KEY REFERENCES customer_account_entries(id) ON DELETE RESTRICT,
 currency_code TEXT NOT NULL CHECK(length(currency_code)=3),
 fraction_digits INTEGER NOT NULL CHECK(fraction_digits BETWEEN 0 AND 3)
)
''');
  // Prior to v17 a customer could not change currency: its current metadata
  // is the authoritative currency of all existing entries.
  await db.customStatement('''
INSERT INTO customer_entry_currencies
 SELECT e.id, c.currency_code, c.fraction_digits
 FROM customer_account_entries e JOIN customer_records c ON c.id=e.customer_id
''');
  await db.customStatement('''
CREATE TRIGGER currency_snapshot_entry AFTER INSERT ON customer_account_entries
BEGIN
 INSERT INTO customer_entry_currencies
 SELECT NEW.id, currency_code, fraction_digits FROM customer_records WHERE id=NEW.customer_id;
END
''');
  for (final table in ['store_currency_changes', 'customer_entry_currencies']) {
    for (final operation in ['UPDATE', 'DELETE']) {
      await db.customStatement('''
CREATE TRIGGER currency_immutable_${table}_${operation.toLowerCase()}
BEFORE $operation ON $table
BEGIN SELECT RAISE(ABORT, 'Currency audit is immutable'); END
''');
    }
  }
  // Existing installations retain their legacy behavior until their first
  // explicit conversion. Afterwards reject obsolete writers, including another
  // process with a cached currency. The conversion sets the profile and audit
  // before updating commercial configuration, all within one transaction.
  for (final (table, code, digits) in [
    ('catalog_products', 'NEW.currency_code', 'NEW.currency_fraction_digits'),
    ('discount_rules', 'NEW.currency_code', 'NEW.currency_fraction_digits'),
    ('customer_records', 'NEW.currency_code', 'NEW.fraction_digits'),
    (
      'saved_draft_records',
      "json_extract(NEW.payload, '\$.currency')",
      "json_extract(NEW.payload, '\$.fractionDigits')",
    ),
    ('sale_records', 'NEW.currency_code', 'NEW.currency_fraction_digits'),
  ]) {
    for (final operation
        in (table == 'sale_records' ? ['INSERT'] : ['INSERT', 'UPDATE'])) {
      await db.customStatement('''
CREATE TRIGGER currency_guard_${table}_${operation.toLowerCase()}
BEFORE $operation ON $table
WHEN EXISTS (SELECT 1 FROM store_currency_changes) AND NOT EXISTS (
 SELECT 1 FROM store_profiles s JOIN store_currency_changes a ON a.store_id=s.id
 WHERE s.slot='primary' AND s.deleted_at IS NULL
 AND a.id=(SELECT MAX(id) FROM store_currency_changes WHERE store_id=s.id)
 AND s.currency_code=$code AND a.target_code=$code AND a.target_digits=$digits
)
BEGIN SELECT RAISE(ABORT, 'Obsolete commercial currency'); END
''');
    }
  }
}
