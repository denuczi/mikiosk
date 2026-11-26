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
part 'app_database_legacy_guards.dart';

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
      await _createCatalogIndexes(this);
      await _createDiscountIndexes(this);
      await _createTaxIndexes(this);
      await _createDraftIndexes(this);
      await _createSaleIndexes(this);
      await _createCheckoutGuards(this);
      await _createStockGuards(this);
      await _createCustomerGuards(this);
      await _createCustomerCreditGuards(this);
      await _createCostGuards(this);
      await _createPriceGuards(this);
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
            await _createCatalogIndexes(this);
            version = 2;
          }
          if (version < 3) {
            await migrator.createTable(discountRules);
            await _createDiscountIndexes(this);
            version = 3;
          }
          if (version < 4) {
            await migrator.createTable(taxRuleRecords);
            await _createTaxIndexes(this);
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
            await _createDraftIndexes(this);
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
            await _createSaleIndexes(this);
          }
          if (from < 8) {
            await migrator.createTable(checkoutAttemptRecords);
            await _createCheckoutGuards(this);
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
            await _createStockGuards(this);
          }
          if (from < 10) {
            await migrator.createTable(customerRecords);
            await migrator.createTable(customerAccountEntries);
            await _createCustomerGuards(this);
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
            await _createCustomerCreditGuards(this);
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
            await _createCostGuards(this);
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
            await _createPriceGuards(this);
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
}
