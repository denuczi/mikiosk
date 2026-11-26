part of 'app_database.dart';

// Historical indexes and triggers. Keep statement order and SQL unchanged.
Future<void> _createCustomerGuards(AppDatabase db) async {
  await db.customStatement(
    'CREATE INDEX idx_customer_store_name ON customer_records '
    '(store_id, name COLLATE NOCASE, id)',
  );
  await db.customStatement(
    'CREATE UNIQUE INDEX idx_customer_account_history ON customer_account_entries '
    '(customer_id, sequence DESC)',
  );
  for (final operation in ['INSERT', 'UPDATE']) {
    await db.customStatement('''
CREATE TRIGGER customer_balance_${operation.toLowerCase()}
BEFORE $operation ON customer_records
WHEN NEW.balance_minor < 0 OR NEW.fraction_digits NOT BETWEEN 0 AND 3
BEGIN SELECT RAISE(ABORT, 'Invalid customer balance'); END
''');
  }
  await db.customStatement('''
CREATE TRIGGER customer_entry_bounds BEFORE INSERT ON customer_account_entries
WHEN NEW.amount_minor <= 0 OR NEW.balance_after_minor < 0
BEGIN SELECT RAISE(ABORT, 'Invalid customer account entry'); END
''');
  for (final operation in ['UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER customer_entry_immutable_${operation.toLowerCase()}
BEFORE $operation ON customer_account_entries
BEGIN SELECT RAISE(ABORT, 'Customer account entries are immutable'); END
''');
  }
}

Future<void> _createCustomerCreditGuards(AppDatabase db) async {
  await db.customStatement(
    'CREATE TABLE customer_selection_revision (revision INTEGER NOT NULL)',
  );
  await db.customStatement(
    'INSERT INTO customer_selection_revision VALUES (0)',
  );
  await db.customStatement(
    'CREATE INDEX idx_customer_active_name ON customer_records (store_id, archived_at, name COLLATE NOCASE, id)',
  );
  await db.customStatement(
    'CREATE UNIQUE INDEX idx_customer_sale_debt ON customer_account_entries (sale_id) WHERE sale_id IS NOT NULL',
  );
  for (final operation in ['INSERT', 'UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER customer_revision_${operation.toLowerCase()}
AFTER $operation ON customer_records
BEGIN UPDATE customer_selection_revision SET revision = revision + 1; END
''');
  }
  await db.customStatement('''
CREATE TRIGGER customer_archive_guard BEFORE UPDATE ON customer_records
WHEN NEW.archived_at IS NOT NULL AND NEW.balance_minor != 0
BEGIN SELECT RAISE(ABORT, 'Customer has outstanding balance'); END
''');
  // Freeze the account during a linked checkout, including archival. The
  // finalizer marks the attempt completed in the same transaction first.
  await db.customStatement('''
CREATE TRIGGER customer_checkout_lock BEFORE UPDATE ON customer_records
WHEN EXISTS (SELECT 1 FROM checkout_attempt_records
 WHERE customer_id = OLD.id AND store_id = OLD.store_id AND state = 'open')
BEGIN SELECT RAISE(ABORT, 'Customer checkout pending'); END
''');
  await db.customStatement('''
CREATE TRIGGER customer_no_delete BEFORE DELETE ON customer_records
BEGIN SELECT RAISE(ABORT, 'Archive customers instead'); END
''');
  for (final table in ['sale_records', 'checkout_attempt_records']) {
    await db.customStatement('''
CREATE TRIGGER ${table}_customer_bounds BEFORE INSERT ON $table
WHEN (NEW.customer_id IS NULL AND (NEW.customer_name IS NOT NULL OR NEW.credit_minor IS NOT NULL))
 OR (NEW.customer_id IS NOT NULL AND (NEW.customer_name IS NULL OR NEW.credit_minor IS NULL OR NEW.credit_minor < 0
 OR NOT EXISTS (SELECT 1 FROM customer_records WHERE id = NEW.customer_id AND store_id = NEW.store_id AND archived_at IS NULL)))
BEGIN SELECT RAISE(ABORT, 'Invalid sale customer'); END
''');
  }
}

Future<void> _createCostGuards(AppDatabase db) async {
  await db.customStatement(
    'CREATE INDEX idx_product_cost_history '
    'ON product_cost_records (product_id, id DESC)',
  );
  for (final (table, column) in [
    ('catalog_products', 'cost_minor'),
    ('sale_line_records', 'unit_cost_minor'),
    ('product_cost_records', 'cost_minor'),
  ]) {
    for (final operation in ['INSERT', 'UPDATE']) {
      await db.customStatement('''
CREATE TRIGGER ${table}_cost_bounds_${operation.toLowerCase()}
BEFORE $operation ON $table
WHEN NEW.$column IS NOT NULL AND
 (typeof(NEW.$column) != 'integer' OR NEW.$column < 0)
BEGIN SELECT RAISE(ABORT, 'Invalid product cost'); END
''');
    }
  }
  await db.customStatement('''
CREATE TRIGGER sale_line_cost_immutable BEFORE UPDATE ON sale_line_records
WHEN OLD.unit_cost_minor IS NOT NEW.unit_cost_minor
BEGIN SELECT RAISE(ABORT, 'Recorded sale cost is immutable'); END
''');
  // A history entry belongs to the same transaction as the catalog write.
  // Inventory changes, name edits and barcode edits do not create entries.
  for (final operation in ['INSERT', 'UPDATE']) {
    final condition = operation == 'INSERT'
        ? 'NEW.cost_minor IS NOT NULL'
        : 'OLD.cost_minor IS NOT NEW.cost_minor OR '
              '(NEW.cost_minor IS NOT NULL AND '
              '(OLD.unit_code != NEW.unit_code OR '
              'OLD.currency_code != NEW.currency_code OR '
              'OLD.currency_fraction_digits != NEW.currency_fraction_digits))';
    await db.customStatement('''
CREATE TRIGGER product_cost_history_${operation.toLowerCase()}
AFTER $operation ON catalog_products WHEN $condition
BEGIN
 INSERT INTO product_cost_records
 (product_id, cost_minor, currency_code, currency_fraction_digits,
 unit_code, recorded_at, device_id)
 VALUES (NEW.id, NEW.cost_minor, NEW.currency_code,
 NEW.currency_fraction_digits, NEW.unit_code, NEW.updated_at, NEW.device_id);
END
''');
  }
  for (final operation in ['UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER product_cost_history_no_${operation.toLowerCase()}
BEFORE $operation ON product_cost_records
BEGIN SELECT RAISE(ABORT, 'Cost history is immutable'); END
''');
  }
}

Future<void> _createPriceGuards(AppDatabase db) async {
  await db.customStatement(
    'CREATE INDEX idx_product_price_history '
    'ON product_price_records (product_id, id DESC)',
  );
  for (final operation in ['INSERT', 'UPDATE']) {
    final condition = operation == 'INSERT'
        ? '1'
        : 'OLD.price_minor IS NOT NEW.price_minor OR '
              'OLD.unit_code != NEW.unit_code OR '
              'OLD.currency_code != NEW.currency_code OR '
              'OLD.currency_fraction_digits != NEW.currency_fraction_digits';
    final baseline = operation == 'INSERT' ? 1 : 0;
    await db.customStatement('''
CREATE TRIGGER product_price_history_${operation.toLowerCase()}
AFTER $operation ON catalog_products WHEN $condition
BEGIN
 INSERT INTO product_price_records
 (product_id, price_minor, currency_code, currency_fraction_digits,
 unit_code, recorded_at, is_baseline, device_id)
 VALUES (NEW.id, NEW.price_minor, NEW.currency_code,
 NEW.currency_fraction_digits, NEW.unit_code, NEW.updated_at, $baseline,
 NEW.device_id);
END
''');
  }
  for (final operation in ['UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER product_price_history_no_${operation.toLowerCase()}
BEFORE $operation ON product_price_records
BEGIN SELECT RAISE(ABORT, 'Price history is immutable'); END
''');
  }
}

Future<void> _createStockGuards(AppDatabase db) async {
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_catalog_barcodes_product '
    'ON catalog_barcodes (product_id, deleted_at)',
  );
  // Global optimistic token for selecting an entire filtered catalog. Every
  // repository barcode mutation also versions its owning product row.
  await db.customStatement(
    'CREATE TABLE catalog_selection_revision (revision INTEGER NOT NULL)',
  );
  await db.customStatement('INSERT INTO catalog_selection_revision VALUES (0)');
  for (final operation in ['INSERT', 'UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER catalog_revision_${operation.toLowerCase()}
AFTER $operation ON catalog_products
BEGIN UPDATE catalog_selection_revision SET revision = revision + 1; END
''');
  }
  for (final operation in ['INSERT', 'UPDATE']) {
    await db.customStatement('''
CREATE TRIGGER stock_bounds_${operation.toLowerCase()}
BEFORE $operation ON catalog_products
WHEN typeof(NEW.stock_steps) != 'integer'
 OR typeof(NEW.reserved_steps) != 'integer'
 OR NEW.stock_steps < 0 OR NEW.stock_steps > 99999 *
 CASE NEW.unit_code WHEN 'each' THEN 1 ELSE 1000 END
 OR NEW.reserved_steps < 0 OR NEW.reserved_steps > NEW.stock_steps
BEGIN SELECT RAISE(ABORT, 'Invalid stock balance'); END
''');
  }
  await db.customStatement('''
CREATE TRIGGER stock_unit_guard BEFORE UPDATE ON catalog_products
WHEN OLD.unit_code != NEW.unit_code AND OLD.stock_steps != 0
BEGIN SELECT RAISE(ABORT, 'Clear stock before changing unit'); END
''');
  await db.customStatement('''
CREATE TRIGGER stock_archive_guard BEFORE UPDATE ON catalog_products
WHEN NEW.deleted_at IS NOT NULL AND OLD.reserved_steps > 0
BEGIN SELECT RAISE(ABORT, 'Stock reserved by checkout'); END
''');
}

Future<void> _createCheckoutGuards(AppDatabase db) async {
  await db.customStatement(
    "CREATE UNIQUE INDEX idx_checkout_open_store "
    "ON checkout_attempt_records (store_id) WHERE state = 'open'",
  );
  // Enforce the lock even across independent repository instances. The
  // successful checkout transitions the attempt before consuming its draft,
  // inside the same transaction; rollback restores both the lock and draft.
  for (final operation in ['UPDATE', 'DELETE']) {
    await db.customStatement('''
CREATE TRIGGER checkout_lock_${operation.toLowerCase()}
BEFORE $operation ON saved_draft_records
WHEN EXISTS (SELECT 1 FROM checkout_attempt_records
 WHERE draft_id = OLD.id AND store_id = OLD.store_id AND state = 'open')
BEGIN SELECT RAISE(ABORT, 'Checkout reconciliation required'); END
''');
  }
}

Future<void> _createSaleIndexes(AppDatabase db) async {
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_sales_history '
    'ON sale_records (store_id, finalized_at DESC, id DESC)',
  );
}

Future<void> _createDraftIndexes(AppDatabase db) async {
  await db.customStatement(
    "CREATE UNIQUE INDEX IF NOT EXISTS idx_drafts_active_store "
    "ON saved_draft_records (store_id) WHERE state = 'active'",
  );
  await db.customStatement(
    "CREATE INDEX IF NOT EXISTS idx_drafts_parked "
    "ON saved_draft_records (store_id, state, updated_at DESC)",
  );
}

Future<void> _createTaxIndexes(AppDatabase db) async {
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS '
    'idx_tax_rule_records_scope ON tax_rule_records (scope, target_id) '
    'WHERE deleted_at IS NULL',
  );
}

Future<void> _createDiscountIndexes(AppDatabase db) async {
  // Unique only among live coupon codes. Matching is case-insensitive.
  await db.customStatement(
    'CREATE UNIQUE INDEX IF NOT EXISTS '
    'idx_discount_rules_coupon ON discount_rules (coupon_code COLLATE NOCASE) '
    'WHERE deleted_at IS NULL AND coupon_code IS NOT NULL',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS '
    'idx_discount_rules_active ON discount_rules (is_active) '
    'WHERE deleted_at IS NULL',
  );
}

Future<void> _createCatalogIndexes(AppDatabase db) async {
  // An inactive barcode can be reclaimed after soft deletion. Only active
  // barcodes must be globally unique across the local catalog.
  await db.customStatement(
    'CREATE UNIQUE INDEX IF NOT EXISTS '
    'idx_active_catalog_barcodes ON catalog_barcodes (value) '
    'WHERE deleted_at IS NULL',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS '
    'idx_catalog_products_category ON catalog_products (category_id) '
    'WHERE deleted_at IS NULL',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS '
    'idx_catalog_products_name ON catalog_products (name COLLATE NOCASE) '
    'WHERE deleted_at IS NULL',
  );
}
