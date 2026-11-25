import 'package:sqlite3/sqlite3.dart';

/// Catalog tables as introduced in schema v2, before unit and image columns.
/// Include real rows so later migrations must preserve merchant data.
void createV2Catalog(Database db) {
  db.execute('''
CREATE TABLE catalog_categories (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
  device_id TEXT NOT NULL, created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL, deleted_at INTEGER, row_version INTEGER NOT NULL
);
CREATE TABLE catalog_products (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
  category_id TEXT REFERENCES catalog_categories (id) ON DELETE RESTRICT,
  price_minor INTEGER NOT NULL, currency_code TEXT NOT NULL,
  currency_fraction_digits INTEGER NOT NULL, is_active INTEGER NOT NULL DEFAULT 1,
  device_id TEXT NOT NULL, created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL, deleted_at INTEGER, row_version INTEGER NOT NULL
);
CREATE TABLE catalog_barcodes (
  id TEXT NOT NULL PRIMARY KEY,
  product_id TEXT NOT NULL REFERENCES catalog_products (id) ON DELETE RESTRICT,
  value TEXT NOT NULL, symbology TEXT NOT NULL, device_id TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
  deleted_at INTEGER, row_version INTEGER NOT NULL
);
CREATE UNIQUE INDEX idx_active_catalog_barcodes ON catalog_barcodes (value)
  WHERE deleted_at IS NULL;
CREATE INDEX idx_catalog_products_category ON catalog_products (category_id)
  WHERE deleted_at IS NULL;
CREATE INDEX idx_catalog_products_name ON catalog_products (name COLLATE NOCASE)
  WHERE deleted_at IS NULL;
INSERT INTO catalog_categories VALUES ('category-1', 'Food', 'dev', 1, 1, NULL, 1);
INSERT INTO catalog_products VALUES
  ('product-1', 'Existing tea', 'category-1', 1250, 'USD', 2, 1, 'dev', 1, 1, NULL, 3),
  ('product-2', 'Archived coffee', 'category-1', 850, 'USD', 2, 1, 'dev', 1, 1, 2, 4);
INSERT INTO catalog_barcodes VALUES
  ('barcode-1', 'product-1', '12345', 'code128', 'dev', 1, 1, NULL, 1);
''');
}

/// Promotions already existed in schema v3.
void createV3Promotions(Database db) {
  db.execute('''
CREATE TABLE discount_rules (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, coupon_code TEXT,
  scope TEXT NOT NULL, target_id TEXT, kind TEXT NOT NULL, value INTEGER NOT NULL,
  currency_code TEXT NOT NULL, currency_fraction_digits INTEGER NOT NULL,
  minimum_subtotal_minor INTEGER NOT NULL, starts_at INTEGER, ends_at INTEGER,
  is_active INTEGER NOT NULL DEFAULT 1, device_id TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
  deleted_at INTEGER, row_version INTEGER NOT NULL
);
CREATE UNIQUE INDEX idx_discount_rules_coupon ON discount_rules (coupon_code COLLATE NOCASE)
  WHERE deleted_at IS NULL AND coupon_code IS NOT NULL;
CREATE INDEX idx_discount_rules_active ON discount_rules (is_active)
  WHERE deleted_at IS NULL;
''');
}

/// Tax definitions were present before the v5 draft migration.
void createV4Taxes(Database db) {
  db.execute('''
CREATE TABLE tax_rule_records (
 id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, scope TEXT NOT NULL,
 target_id TEXT, mode TEXT NOT NULL, rate_basis_points INTEGER NOT NULL,
 is_active INTEGER NOT NULL DEFAULT 1, device_id TEXT NOT NULL,
 created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
 deleted_at INTEGER, row_version INTEGER NOT NULL
);
CREATE INDEX idx_tax_rule_records_scope ON tax_rule_records (scope, target_id)
 WHERE deleted_at IS NULL;
''');
}
