import 'package:sqlite3/sqlite3.dart';

/// Remove the v11 additions from a current fixture before simulating an older
/// version. Production migrations never drop these columns or triggers.
void removeV11CustomerCredit(Database db) {
  removeV12Costs(db);
  for (final trigger in [
    'customer_revision_insert',
    'customer_revision_update',
    'customer_revision_delete',
    'customer_archive_guard',
    'customer_checkout_lock',
    'customer_no_delete',
    'sale_records_customer_bounds',
    'checkout_attempt_records_customer_bounds',
  ]) {
    db.execute('DROP TRIGGER $trigger');
  }
  db.execute('DROP INDEX idx_customer_active_name');
  db.execute('DROP INDEX idx_customer_sale_debt');
  db.execute('DROP INDEX IF EXISTS idx_sales_customer_history');
  db.execute('DROP TABLE customer_selection_revision');
  for (final table in ['sale_records', 'checkout_attempt_records']) {
    for (final column in ['customer_id', 'customer_name', 'credit_minor']) {
      db.execute('ALTER TABLE $table DROP COLUMN $column');
    }
  }
  db.execute('ALTER TABLE customer_records DROP COLUMN archived_at');
  db.execute('ALTER TABLE customer_account_entries DROP COLUMN sale_id');
}

/// Recreate the v11 cost-free layout for migration tests only.
void removeV12Costs(Database db) {
  removeV13Prices(db);
  db.execute('DROP TRIGGER sale_line_cost_immutable');
  for (final table in [
    'catalog_products',
    'sale_line_records',
    'product_cost_records',
  ]) {
    for (final operation in ['insert', 'update']) {
      db.execute('DROP TRIGGER ${table}_cost_bounds_$operation');
    }
  }
  for (final trigger in [
    'product_cost_history_insert',
    'product_cost_history_update',
    'product_cost_history_no_update',
    'product_cost_history_no_delete',
  ]) {
    db.execute('DROP TRIGGER $trigger');
  }
  db.execute('DROP TABLE product_cost_records');
  db.execute('ALTER TABLE catalog_products DROP COLUMN cost_minor');
  db.execute('ALTER TABLE sale_line_records DROP COLUMN unit_cost_minor');
}

/// Recreate the v12 layout without the selling-price ledger.
void removeV13Prices(Database db) {
  removeV14Inventory(db);
  for (final trigger in [
    'product_price_history_insert',
    'product_price_history_update',
    'product_price_history_no_update',
    'product_price_history_no_delete',
  ]) {
    db.execute('DROP TRIGGER $trigger');
  }
  db.execute('DROP TABLE product_price_records');
}

/// Restore a v13 fixture without the inventory ledger (tests only).
void removeV14Inventory(Database db) {
  removeV17Currency(db);
  db.execute('DROP TABLE store_profile_details');
  db.execute('DROP TABLE inventory_adjustment_details');
  db.execute('DROP TRIGGER inventory_opening');
  db.execute('DROP TRIGGER inventory_adjustment');
  db.execute('DROP TABLE inventory_movements');
}

/// Recreate the pre-v17 layout for migration fixtures only.
void removeV17Currency(Database db) {
  removeV18Currency(db);
  final triggers = db.select(
    "SELECT name FROM sqlite_master WHERE type='trigger' AND name LIKE 'currency_%'",
  );
  for (final row in triggers) {
    db.execute('DROP TRIGGER "${row['name']}"');
  }
  db.execute('DROP TABLE IF EXISTS customer_entry_currencies');
  db.execute('DROP TABLE IF EXISTS store_currency_changes');
}

/// Remove v18-only additions while retaining the existing v17 audit.
void removeV18Currency(Database db) {
  removeV19Cash(db);
  final triggers = db.select(
    "SELECT name FROM sqlite_master WHERE type='trigger' AND (name LIKE 'currency_revision_%' OR name LIKE 'currency_integrity_%')",
  );
  for (final row in triggers) {
    db.execute('DROP TRIGGER "${row['name']}"');
  }
  db.execute('DROP TABLE IF EXISTS currency_promotion_changes');
  db.execute('DROP TABLE IF EXISTS currency_change_details');
  db.execute('DROP TABLE IF EXISTS currency_plan_revision');
}

/// Downgrade only test fixtures, never production data.
void removeV19Cash(Database db) {
  removeV20Expenses(db);
  final triggers = db.select(
    "SELECT name FROM sqlite_master WHERE type='trigger' AND name GLOB 'cash_*'",
  );
  for (final row in triggers) {
    db.execute('DROP TRIGGER "${row['name']}"');
  }
  db.execute('DROP VIEW IF EXISTS cash_session_totals');
  db.execute('DROP TABLE IF EXISTS cash_movements');
  db.execute('DROP TABLE IF EXISTS cash_session_sales');
  db.execute('DROP TABLE IF EXISTS cash_sessions');
}

/// Remove only v20 objects when constructing historical test fixtures.
void removeV20Expenses(Database db) {
  removeV22Returns(db);
  final triggers = db.select(
    "SELECT name FROM sqlite_master WHERE type='trigger' AND name GLOB 'expense_*'",
  );
  for (final row in triggers) {
    db.execute('DROP TRIGGER "${row['name']}"');
  }
  db.execute('DROP TABLE IF EXISTS expense_cash_links');
  db.execute('DROP TABLE IF EXISTS expense_records');
  db.execute('DROP TABLE IF EXISTS expense_categories');
}

/// Remove v22-only objects before testing older schemas.
void removeV22Returns(Database db) {
  final triggers = db.select(
    "SELECT name FROM sqlite_master WHERE type='trigger' AND name GLOB 'return_*'",
  );
  for (final row in triggers) {
    db.execute('DROP TRIGGER "${row['name']}"');
  }
  for (final table in [
    'sale_return_attempts',
    'sale_return_stock_links',
    'sale_return_cash_links',
    'sale_return_payments',
    'sale_return_lines',
    'sale_returns',
  ]) {
    db.execute('DROP TABLE IF EXISTS $table');
  }
}
