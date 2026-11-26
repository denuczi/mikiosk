import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'app_storage.dart';
import 'inventory_ledger_schema.dart';
import 'inventory_unit_migration.dart';
import 'inventory_adjustment_schema.dart';
import 'store_profile_schema.dart';
import 'store_currency_schema.dart';
import 'store_currency_integrity_schema.dart';
import 'cash_register_schema.dart';
import 'expense_schema.dart';
import 'expense_reporting_schema.dart';
import 'sale_return_schema.dart';
import 'purchase_schema.dart';
import 'commercial_audit_schema.dart';
import 'report_performance_schema.dart';

part 'app_database.g.dart';

/// Every persistent row has an origin device and UTC epoch timestamps.
/// Records that represent future financial events will be append-only.
class StoreProfiles extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get slot => text().unique()();
  TextColumn get businessName => text().withLength(min: 1, max: 120)();
  TextColumn get countryPackId => text()();
  IntColumn get countryPackVersion => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  TextColumn get locale => text()();
  TextColumn get deviceId => text().withLength(min: 36, max: 36)();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Categories and products are tombstoned rather than physically deleted.
/// Inventory movements and sale snapshots are introduced in later milestones.
class CatalogCategories extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get deviceId => text().withLength(min: 36, max: 36)();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CatalogProducts extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get categoryId => text().nullable().references(
    CatalogCategories,
    #id,
    onDelete: KeyAction.restrict,
  )();
  IntColumn get priceMinor => integer().named('price_minor')();
  IntColumn get costMinor => integer().nullable()();
  IntColumn get stockSteps => integer().withDefault(const Constant(0))();
  IntColumn get reservedSteps => integer().withDefault(const Constant(0))();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  TextColumn get unitCode => text().withDefault(const Constant('each'))();

  /// Portable reference to an application-managed image file. Null means the
  /// product has no primary image; archived products keep their reference.
  TextColumn get imagePath => text().named('image_path').nullable()();
  IntColumn get currencyFractionDigits =>
      integer().named('currency_fraction_digits')();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get deviceId => text().withLength(min: 36, max: 36)();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Append-only cost changes. A null value means the acquisition cost is unknown.
class ProductCostRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get productId =>
      text().references(CatalogProducts, #id, onDelete: KeyAction.restrict)();
  IntColumn get costMinor => integer().nullable()();
  TextColumn get currencyCode => text()();
  IntColumn get currencyFractionDigits => integer()();
  TextColumn get unitCode => text()();
  IntColumn get recordedAt => integer()();
  TextColumn get deviceId => text()();
}

/// Sale-price changes, independent of acquisition costs. Baselines record
/// the observed price, not an inferred historical change.
class ProductPriceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get productId =>
      text().references(CatalogProducts, #id, onDelete: KeyAction.restrict)();
  IntColumn get priceMinor => integer()();
  TextColumn get currencyCode => text()();
  IntColumn get currencyFractionDigits => integer()();
  TextColumn get unitCode => text()();
  IntColumn get recordedAt => integer()();
  BoolColumn get isBaseline => boolean()();
  TextColumn get deviceId => text()();
}

class CatalogBarcodes extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get productId =>
      text().references(CatalogProducts, #id, onDelete: KeyAction.restrict)();
  TextColumn get value => text().withLength(min: 1, max: 64)();
  TextColumn get symbology => text()();
  TextColumn get deviceId => text().withLength(min: 36, max: 36)();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Saved promotions and coupons are versioned, soft-deleted configuration.
/// Finalized sales will store snapshots rather than referencing editable rules.
class DiscountRules extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get couponCode => text().nullable()();
  TextColumn get scope => text()();
  TextColumn get targetId => text().nullable()();
  TextColumn get kind => text()();
  IntColumn get value => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get currencyFractionDigits => integer()();
  IntColumn get minimumSubtotalMinor =>
      integer().named('minimum_subtotal_minor')();
  IntColumn get startsAt => integer().named('starts_at').nullable()();
  IntColumn get endsAt => integer().named('ends_at').nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get deviceId => text().withLength(min: 36, max: 36)();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Administrative tax rules are configuration only. A separate audited
/// engine must interpret them before any tax can affect a cart or receipt.
class TaxRuleRecords extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get scope => text()();
  TextColumn get targetId => text().nullable()();
  TextColumn get mode => text()();
  IntColumn get rateBasisPoints => integer().named('rate_basis_points')();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get deviceId => text().withLength(min: 36, max: 36)();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Drafts are mutable work in progress, never financial ledger entries.
/// Their serialized cart is validated on every read before use.
class SavedDraftRecords extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get storeId =>
      text().references(StoreProfiles, #id, onDelete: KeyAction.restrict)();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  TextColumn get state => text()();
  TextColumn get payload => text()();
  TextColumn get couponCode => text().nullable()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
  IntColumn get rowVersion => integer().named('row_version')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Append-only financial snapshots. Draft IDs are unique consumption keys,
/// deliberately not foreign keys: the consumed draft is removed atomically.
class SaleRecords extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get draftId => text().unique()();
  IntColumn get draftVersion => integer()();
  TextColumn get storeId =>
      text().references(StoreProfiles, #id, onDelete: KeyAction.restrict)();
  TextColumn get deviceId => text()();
  IntColumn get finalizedAt => integer()();
  TextColumn get packId => text()();
  IntColumn get packVersion => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get currencyFractionDigits => integer()();
  IntColumn get orderDiscountBasisPoints => integer()();
  IntColumn get subtotalMinor => integer()();
  IntColumn get lineDiscountMinor => integer()();
  IntColumn get orderDiscountMinor => integer()();
  IntColumn get promotionDiscountMinor => integer()();
  IntColumn get includedTaxMinor => integer()();
  IntColumn get addedTaxMinor => integer()();
  IntColumn get totalMinor => integer()();
  TextColumn get promotionId => text().nullable()();
  TextColumn get promotionName => text().nullable()();
  TextColumn get couponCode => text().nullable()();
  TextColumn get customerId => text().nullable().references(
    CustomerRecords,
    #id,
    onDelete: KeyAction.restrict,
  )();
  TextColumn get customerName => text().nullable()();
  IntColumn get creditMinor => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// No foreign key to editable catalog or tax records: history owns its values.
class SaleLineRecords extends Table {
  TextColumn get saleId =>
      text().references(SaleRecords, #id, onDelete: KeyAction.restrict)();
  IntColumn get position => integer()();
  TextColumn get productId => text()();
  TextColumn get name => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get unitCode => text()();
  IntColumn get quantity => integer()();
  IntColumn get unitPriceMinor => integer()();
  IntColumn get unitCostMinor => integer().nullable()();
  IntColumn get grossMinor => integer()();
  IntColumn get lineDiscountBasisPoints => integer()();
  IntColumn get lineDiscountMinor => integer()();
  IntColumn get orderDiscountMinor => integer()();
  IntColumn get promotionDiscountMinor => integer()();
  TextColumn get taxId => text().nullable()();
  TextColumn get taxName => text().nullable()();
  TextColumn get taxMode => text().nullable()();
  IntColumn get taxRateBasisPoints => integer().nullable()();
  IntColumn get taxMinor => integer()();
  IntColumn get totalMinor => integer()();

  @override
  Set<Column<Object>> get primaryKey => {saleId, position};
}

class SalePaymentRecords extends Table {
  TextColumn get saleId =>
      text().references(SaleRecords, #id, onDelete: KeyAction.restrict)();
  IntColumn get position => integer()();
  TextColumn get kind => text()();
  IntColumn get appliedMinor => integer()();
  IntColumn get receivedMinor => integer()();
  IntColumn get changeMinor => integer()();
  TextColumn get reference => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {saleId, position};
}

/// An immutable checkout plan and its durable confirmation progress.
/// The draft ID is retained after the draft is consumed; only open plans lock it.
class CheckoutAttemptRecords extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get storeId =>
      text().references(StoreProfiles, #id, onDelete: KeyAction.restrict)();
  TextColumn get draftId => text()();
  TextColumn get state => text().customConstraint(
    "NOT NULL CHECK (state IN ('open', 'completed', 'abandoned', 'superseded'))",
  )();
  TextColumn get replacesId => text().nullable()();
  TextColumn get payload => text()();
  TextColumn get customerId => text().nullable().references(
    CustomerRecords,
    #id,
    onDelete: KeyAction.restrict,
  )();
  TextColumn get customerName => text().nullable()();
  IntColumn get creditMinor => integer().nullable()();
  IntColumn get confirmedCount => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Local customer identity. Balances are maintained with the append-only
/// account entries in a single transaction, never edited directly by the UI.
class CustomerRecords extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get storeId =>
      text().references(StoreProfiles, #id, onDelete: KeyAction.restrict)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get identification => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get fractionDigits => integer()();
  IntColumn get balanceMinor => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get rowVersion => integer()();
  IntColumn get archivedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Manual account entries are not sale payments or cash movements. Future
/// credit sales will use separate, transactionally linked receivables.
@DataClassName('CustomerAccountRow')
class CustomerAccountEntries extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get customerId =>
      text().references(CustomerRecords, #id, onDelete: KeyAction.restrict)();
  TextColumn get saleId => text().nullable().references(
    SaleRecords,
    #id,
    onDelete: KeyAction.restrict,
  )();
  TextColumn get kind => text().customConstraint(
    "NOT NULL CHECK (kind IN ('debt', 'repayment'))",
  )();
  IntColumn get amountMinor => integer()();
  IntColumn get balanceAfterMinor => integer()();
  IntColumn get sequence => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get deviceId => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    StoreProfiles,
    CatalogCategories,
    CatalogProducts,
    ProductCostRecords,
    ProductPriceRecords,
    CatalogBarcodes,
    DiscountRules,
    TaxRuleRecords,
    SavedDraftRecords,
    SaleRecords,
    SaleLineRecords,
    SalePaymentRecords,
    CheckoutAttemptRecords,
    CustomerRecords,
    CustomerAccountEntries,
  ],
)
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Application-support storage remains distinct from exported backups.
  /// The app never writes SQLite files beside the Windows executable.
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'mikiosk',
      native: DriftNativeOptions(databaseDirectory: resolveAppStorageDirectory),
    ),
  );

  @override
  int get schemaVersion => 27;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createCatalogIndexes();
      await _createDiscountIndexes();
      await _createTaxIndexes();
      await _createDraftIndexes();
      await _createSaleIndexes();
      await _createCheckoutGuards();
      await _createStockGuards();
      await _createCustomerGuards();
      await _createCustomerCreditGuards();
      await _createCostGuards();
      await _createPriceGuards();
      await createInventoryLedger(this, migrating: false);
      await createInventoryAdjustmentDetails(this);
      await createStoreProfileDetails(this);
      await createStoreCurrencySchema(this);
      await createStoreCurrencyIntegritySchema(this);
      await createCashRegisterSchema(this);
      await createExpenseSchema(this);
      await createExpenseReportingSchema(this);
      await createSaleReturnSchema(this);
      await createPurchaseSchema(this);
      await createCommercialAuditSchema(this);
      await createReportPerformanceSchema(this);
    },
    onUpgrade: (migrator, from, to) async {
      // SQLite cannot change foreign_keys inside a transaction. Rebuilding the
      // referenced ledger requires disabling enforcement on this connection
      // before BEGIN and validating all references before COMMIT.
      final rebuildLedger = from >= 14 && from < 23;
      if (rebuildLedger) {
        await customStatement('PRAGMA foreign_keys = OFF');
      }
      try {
        await transaction(() async {
          // Each step is additive and preserves merchant data. A fresh catalog
          // table from v1 already carries the columns introduced by later steps.
          if (to != 27 || from < 1 || from >= to) {
            throw StateError('Unsupported database migration $from → $to');
          }
          var version = from;
          if (version < 2) {
            await migrator.createTable(catalogCategories);
            await migrator.createTable(catalogProducts);
            await migrator.createTable(catalogBarcodes);
            await _createCatalogIndexes();
            version = 2;
          }
          if (version < 3) {
            await migrator.createTable(discountRules);
            await _createDiscountIndexes();
            version = 3;
          }
          if (version < 4) {
            await migrator.createTable(taxRuleRecords);
            await _createTaxIndexes();
            version = 4;
          }
          if (version < 5) {
            if (from >= 2) {
              await migrator.addColumn(
                catalogProducts,
                catalogProducts.unitCode,
              );
            }
            await migrator.createTable(savedDraftRecords);
            await _createDraftIndexes();
            version = 5;
          }
          if (version < 6 && from >= 2) {
            await migrator.addColumn(
              catalogProducts,
              catalogProducts.imagePath,
            );
          }
          if (version < 7) {
            await migrator.createTable(saleRecords);
            await migrator.createTable(saleLineRecords);
            await migrator.createTable(salePaymentRecords);
            await _createSaleIndexes();
          }
          if (from < 8) {
            await migrator.createTable(checkoutAttemptRecords);
            await _createCheckoutGuards();
          }
          if (from < 9) {
            // A v8 payment may already have been received, but has no stock
            // reservation. Never invent opening balances for such a transaction.
            final open = await customSelect(
              "SELECT id FROM checkout_attempt_records WHERE state = 'open' LIMIT 1",
            ).getSingleOrNull();
            if (open != null) {
              throw StateError(
                'Resolve the pending checkout using v8 before upgrading',
              );
            }
            if (from >= 2) {
              await migrator.addColumn(
                catalogProducts,
                catalogProducts.stockSteps,
              );
              await migrator.addColumn(
                catalogProducts,
                catalogProducts.reservedSteps,
              );
            }
            await _createStockGuards();
          }
          if (from < 10) {
            await migrator.createTable(customerRecords);
            await migrator.createTable(customerAccountEntries);
            await _createCustomerGuards();
          }
          // Newly created tables already contain the current nullable columns.
          if (from >= 7 && from < 11) {
            await migrator.addColumn(saleRecords, saleRecords.customerId);
            await migrator.addColumn(saleRecords, saleRecords.customerName);
            await migrator.addColumn(saleRecords, saleRecords.creditMinor);
          }
          if (from >= 8 && from < 11) {
            await migrator.addColumn(
              checkoutAttemptRecords,
              checkoutAttemptRecords.customerId,
            );
            await migrator.addColumn(
              checkoutAttemptRecords,
              checkoutAttemptRecords.customerName,
            );
            await migrator.addColumn(
              checkoutAttemptRecords,
              checkoutAttemptRecords.creditMinor,
            );
          }
          if (from == 10) {
            await migrator.addColumn(
              customerRecords,
              customerRecords.archivedAt,
            );
            await migrator.addColumn(
              customerAccountEntries,
              customerAccountEntries.saleId,
            );
          }
          if (from < 11) {
            await _createCustomerCreditGuards();
          }
          // Freshly created catalog/sale tables already have the nullable columns.
          if (from < 12) {
            if (from >= 2) {
              await migrator.addColumn(
                catalogProducts,
                catalogProducts.costMinor,
              );
            }
            if (from >= 7) {
              await migrator.addColumn(
                saleLineRecords,
                saleLineRecords.unitCostMinor,
              );
            }
            await migrator.createTable(productCostRecords);
            await _createCostGuards();
          }
          if (from < 13) {
            await migrator.createTable(productPriceRecords);
            // The original price-change dates are unknown. Record only the price
            // observed at migration, including archived products.
            await customStatement('''
INSERT INTO product_price_records
 (product_id, price_minor, currency_code, currency_fraction_digits,
 unit_code, recorded_at, is_baseline, device_id)
 SELECT id, price_minor, currency_code, currency_fraction_digits,
 unit_code, CAST(strftime('%s', 'now') AS INTEGER) * 1000, 1, device_id
 FROM catalog_products
''');
            await _createPriceGuards();
          }
          if (from < 14) {
            await createInventoryLedger(this, migrating: true);
          }
          if (from < 15) {
            await createInventoryAdjustmentDetails(this);
          }
          if (from < 16) {
            await createStoreProfileDetails(this);
          }
          if (from < 17) {
            await createStoreCurrencySchema(this);
          }
          if (from < 18) {
            await createStoreCurrencyIntegritySchema(this);
          }
          if (from < 19) {
            await createCashRegisterSchema(this);
          }
          if (from < 20) {
            await createExpenseSchema(this);
          }
          if (from < 21) {
            await createExpenseReportingSchema(this);
          }
          if (from < 22) {
            await createSaleReturnSchema(this);
          }
          if (rebuildLedger) {
            await expandInventoryUnits(this);
          }
          if (from < 24) {
            await createPurchaseSchema(this);
          }
          if (from < 25) {
            await createCommercialAuditSchema(this);
          } else if (from < 26) {
            await customStatement(commercialAuditNoReplaceStatement);
          }
          if (from < 27) {
            await createReportPerformanceSchema(this);
          }
        });
      } finally {
        if (rebuildLedger) {
          await customStatement('PRAGMA foreign_keys = ON');
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA busy_timeout = 5000');
      // Also install this supporting index for existing v11 databases.
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_sales_customer_history '
        'ON sale_records (store_id, customer_id, finalized_at DESC, id DESC)',
      );
    },
  );

  Future<void> _createCustomerGuards() async {
    await customStatement(
      'CREATE INDEX idx_customer_store_name ON customer_records '
      '(store_id, name COLLATE NOCASE, id)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX idx_customer_account_history ON customer_account_entries '
      '(customer_id, sequence DESC)',
    );
    for (final operation in ['INSERT', 'UPDATE']) {
      await customStatement('''
CREATE TRIGGER customer_balance_${operation.toLowerCase()}
BEFORE $operation ON customer_records
WHEN NEW.balance_minor < 0 OR NEW.fraction_digits NOT BETWEEN 0 AND 3
BEGIN SELECT RAISE(ABORT, 'Invalid customer balance'); END
''');
    }
    await customStatement('''
CREATE TRIGGER customer_entry_bounds BEFORE INSERT ON customer_account_entries
WHEN NEW.amount_minor <= 0 OR NEW.balance_after_minor < 0
BEGIN SELECT RAISE(ABORT, 'Invalid customer account entry'); END
''');
    for (final operation in ['UPDATE', 'DELETE']) {
      await customStatement('''
CREATE TRIGGER customer_entry_immutable_${operation.toLowerCase()}
BEFORE $operation ON customer_account_entries
BEGIN SELECT RAISE(ABORT, 'Customer account entries are immutable'); END
''');
    }
  }

  Future<void> _createCustomerCreditGuards() async {
    await customStatement(
      'CREATE TABLE customer_selection_revision (revision INTEGER NOT NULL)',
    );
    await customStatement('INSERT INTO customer_selection_revision VALUES (0)');
    await customStatement(
      'CREATE INDEX idx_customer_active_name ON customer_records (store_id, archived_at, name COLLATE NOCASE, id)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX idx_customer_sale_debt ON customer_account_entries (sale_id) WHERE sale_id IS NOT NULL',
    );
    for (final operation in ['INSERT', 'UPDATE', 'DELETE']) {
      await customStatement('''
CREATE TRIGGER customer_revision_${operation.toLowerCase()}
AFTER $operation ON customer_records
BEGIN UPDATE customer_selection_revision SET revision = revision + 1; END
''');
    }
    await customStatement('''
CREATE TRIGGER customer_archive_guard BEFORE UPDATE ON customer_records
WHEN NEW.archived_at IS NOT NULL AND NEW.balance_minor != 0
BEGIN SELECT RAISE(ABORT, 'Customer has outstanding balance'); END
''');
    // Freeze the account during a linked checkout, including archival. The
    // finalizer marks the attempt completed in the same transaction first.
    await customStatement('''
CREATE TRIGGER customer_checkout_lock BEFORE UPDATE ON customer_records
WHEN EXISTS (SELECT 1 FROM checkout_attempt_records
 WHERE customer_id = OLD.id AND store_id = OLD.store_id AND state = 'open')
BEGIN SELECT RAISE(ABORT, 'Customer checkout pending'); END
''');
    await customStatement('''
CREATE TRIGGER customer_no_delete BEFORE DELETE ON customer_records
BEGIN SELECT RAISE(ABORT, 'Archive customers instead'); END
''');
    for (final table in ['sale_records', 'checkout_attempt_records']) {
      await customStatement('''
CREATE TRIGGER ${table}_customer_bounds BEFORE INSERT ON $table
WHEN (NEW.customer_id IS NULL AND (NEW.customer_name IS NOT NULL OR NEW.credit_minor IS NOT NULL))
 OR (NEW.customer_id IS NOT NULL AND (NEW.customer_name IS NULL OR NEW.credit_minor IS NULL OR NEW.credit_minor < 0
 OR NOT EXISTS (SELECT 1 FROM customer_records WHERE id = NEW.customer_id AND store_id = NEW.store_id AND archived_at IS NULL)))
BEGIN SELECT RAISE(ABORT, 'Invalid sale customer'); END
''');
    }
  }

  Future<void> _createCostGuards() async {
    await customStatement(
      'CREATE INDEX idx_product_cost_history '
      'ON product_cost_records (product_id, id DESC)',
    );
    for (final (table, column) in [
      ('catalog_products', 'cost_minor'),
      ('sale_line_records', 'unit_cost_minor'),
      ('product_cost_records', 'cost_minor'),
    ]) {
      for (final operation in ['INSERT', 'UPDATE']) {
        await customStatement('''
CREATE TRIGGER ${table}_cost_bounds_${operation.toLowerCase()}
BEFORE $operation ON $table
WHEN NEW.$column IS NOT NULL AND
 (typeof(NEW.$column) != 'integer' OR NEW.$column < 0)
BEGIN SELECT RAISE(ABORT, 'Invalid product cost'); END
''');
      }
    }
    await customStatement('''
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
      await customStatement('''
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
      await customStatement('''
CREATE TRIGGER product_cost_history_no_${operation.toLowerCase()}
BEFORE $operation ON product_cost_records
BEGIN SELECT RAISE(ABORT, 'Cost history is immutable'); END
''');
    }
  }

  Future<void> _createPriceGuards() async {
    await customStatement(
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
      await customStatement('''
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
      await customStatement('''
CREATE TRIGGER product_price_history_no_${operation.toLowerCase()}
BEFORE $operation ON product_price_records
BEGIN SELECT RAISE(ABORT, 'Price history is immutable'); END
''');
    }
  }

  Future<void> _createStockGuards() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_catalog_barcodes_product '
      'ON catalog_barcodes (product_id, deleted_at)',
    );
    // Global optimistic token for selecting an entire filtered catalog. Every
    // repository barcode mutation also versions its owning product row.
    await customStatement(
      'CREATE TABLE catalog_selection_revision (revision INTEGER NOT NULL)',
    );
    await customStatement('INSERT INTO catalog_selection_revision VALUES (0)');
    for (final operation in ['INSERT', 'UPDATE', 'DELETE']) {
      await customStatement('''
CREATE TRIGGER catalog_revision_${operation.toLowerCase()}
AFTER $operation ON catalog_products
BEGIN UPDATE catalog_selection_revision SET revision = revision + 1; END
''');
    }
    for (final operation in ['INSERT', 'UPDATE']) {
      await customStatement('''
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
    await customStatement('''
CREATE TRIGGER stock_unit_guard BEFORE UPDATE ON catalog_products
WHEN OLD.unit_code != NEW.unit_code AND OLD.stock_steps != 0
BEGIN SELECT RAISE(ABORT, 'Clear stock before changing unit'); END
''');
    await customStatement('''
CREATE TRIGGER stock_archive_guard BEFORE UPDATE ON catalog_products
WHEN NEW.deleted_at IS NOT NULL AND OLD.reserved_steps > 0
BEGIN SELECT RAISE(ABORT, 'Stock reserved by checkout'); END
''');
  }

  Future<void> _createCheckoutGuards() async {
    await customStatement(
      "CREATE UNIQUE INDEX idx_checkout_open_store "
      "ON checkout_attempt_records (store_id) WHERE state = 'open'",
    );
    // Enforce the lock even across independent repository instances. The
    // successful checkout transitions the attempt before consuming its draft,
    // inside the same transaction; rollback restores both the lock and draft.
    for (final operation in ['UPDATE', 'DELETE']) {
      await customStatement('''
CREATE TRIGGER checkout_lock_${operation.toLowerCase()}
BEFORE $operation ON saved_draft_records
WHEN EXISTS (SELECT 1 FROM checkout_attempt_records
 WHERE draft_id = OLD.id AND store_id = OLD.store_id AND state = 'open')
BEGIN SELECT RAISE(ABORT, 'Checkout reconciliation required'); END
''');
    }
  }

  Future<void> _createSaleIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_history '
      'ON sale_records (store_id, finalized_at DESC, id DESC)',
    );
  }

  Future<void> _createDraftIndexes() async {
    await customStatement(
      "CREATE UNIQUE INDEX IF NOT EXISTS idx_drafts_active_store "
      "ON saved_draft_records (store_id) WHERE state = 'active'",
    );
    await customStatement(
      "CREATE INDEX IF NOT EXISTS idx_drafts_parked "
      "ON saved_draft_records (store_id, state, updated_at DESC)",
    );
  }

  Future<void> _createTaxIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS '
      'idx_tax_rule_records_scope ON tax_rule_records (scope, target_id) '
      'WHERE deleted_at IS NULL',
    );
  }

  Future<void> _createDiscountIndexes() async {
    // Unique only among live coupon codes. Matching is case-insensitive.
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS '
      'idx_discount_rules_coupon ON discount_rules (coupon_code COLLATE NOCASE) '
      'WHERE deleted_at IS NULL AND coupon_code IS NOT NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS '
      'idx_discount_rules_active ON discount_rules (is_active) '
      'WHERE deleted_at IS NULL',
    );
  }

  Future<void> _createCatalogIndexes() async {
    // An inactive barcode can be reclaimed after soft deletion. Only active
    // barcodes must be globally unique across the local catalog.
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS '
      'idx_active_catalog_barcodes ON catalog_barcodes (value) '
      'WHERE deleted_at IS NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS '
      'idx_catalog_products_category ON catalog_products (category_id) '
      'WHERE deleted_at IS NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS '
      'idx_catalog_products_name ON catalog_products (name COLLATE NOCASE) '
      'WHERE deleted_at IS NULL',
    );
  }
}
