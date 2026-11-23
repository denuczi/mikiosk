import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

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
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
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

@DriftDatabase(
  tables: [
    StoreProfiles,
    CatalogCategories,
    CatalogProducts,
    CatalogBarcodes,
    DiscountRules,
    TaxRuleRecords,
  ],
)
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Application-support storage remains distinct from exported backups.
  /// The app never writes SQLite files beside the Windows executable.
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'kiosk_pos',
      native: DriftNativeOptions(
        databaseDirectory: () async => getApplicationSupportDirectory(),
      ),
    ),
  );

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createCatalogIndexes();
      await _createDiscountIndexes();
      await _createTaxIndexes();
    },
    onUpgrade: (migrator, from, to) async {
      // Every supported starting schema migrates to v4 without deleting rows.
      if (to == 4 && from >= 1 && from <= 3) {
        if (from == 1) {
          await migrator.createTable(catalogCategories);
          await migrator.createTable(catalogProducts);
          await migrator.createTable(catalogBarcodes);
          await _createCatalogIndexes();
        }
        if (from <= 2) {
          await migrator.createTable(discountRules);
          await _createDiscountIndexes();
        }
        await migrator.createTable(taxRuleRecords);
        await _createTaxIndexes();
        return;
      }
      throw StateError('Unsupported database migration $from → $to');
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );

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
