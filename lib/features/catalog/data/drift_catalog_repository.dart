import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../domain/barcode_labels.dart';
import '../domain/catalog_barcode.dart';
import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';
import '../domain/stock_quantity.dart';
import '../domain/product_cost_history.dart';

part 'drift_catalog_queries.dart';

abstract class _CatalogReadContext
    implements CatalogRepository, BarcodeLabelRepository {
  const _CatalogReadContext(this._database, this._access);

  final AppDatabase _database;
  final CommercialAccess _access;
}

/// Converts domain commands to versioned SQLite writes. Product and barcode
/// changes share one transaction; a conflicting barcode never creates a
/// partially persisted product.
final class DriftCatalogRepository extends _CatalogReadContext
    with _CatalogQueries {
  const DriftCatalogRepository(
    AppDatabase database,
    this._ids, {
    this._currencyEpoch = 0,
    required CommercialAccess access,
  }) : super(database, access);
  final int _currencyEpoch;

  DriftCatalogRepository forCurrencyEpoch(int epoch) => DriftCatalogRepository(
    _database,
    _ids,
    currencyEpoch: epoch,
    access: _access,
  );

  final IdGenerator _ids;

  @override
  Future<List<CatalogItem>> loadLabelProducts(List<String> ids) =>
      _database.transaction(() async {
        _access.require(AccessAction.manageCatalog);
        _validateLabelIds(ids);
        await requireCurrencyEpoch(_database, _currencyEpoch);
        final items = <CatalogItem>[];
        for (final id in ids) {
          final item = await findSellableById(id);
          if (item == null) {
            throw const CatalogException(CatalogErrorCode.staleRecord);
          }
          items.add(item);
        }
        _access.require(AccessAction.manageCatalog);
        return List.unmodifiable(items);
      });

  void _validateLabelIds(List<String> ids) {
    if (ids.isEmpty ||
        ids.length > maxLabelProducts ||
        ids.toSet().length != ids.length) {
      throw ArgumentError('Invalid label product selection');
    }
  }

  Future<bool> _barcodeWasUsed(String value) async =>
      await (_database.select(_database.catalogBarcodes)
            ..where((row) => row.value.equals(value))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<List<String>> _unusedInternalBarcodes(int count) async {
    final codes = <String>{};
    for (var attempt = 0; attempt < 32 && codes.length < count; attempt++) {
      // A bounded IN query checks retired and live codes in one pass without
      // adding an index that would invalidate existing v23 backup signatures.
      final candidates = <String>{};
      for (var index = codes.length; index < count; index++) {
        candidates.add(newInternalBarcode());
      }
      candidates.removeAll(codes);
      if (candidates.isEmpty) continue;
      final existing = await _database
          .customSelect(
            'SELECT DISTINCT value FROM catalog_barcodes WHERE value IN '
            '(${List.filled(candidates.length, '?').join(',')})',
            variables: candidates.map(Variable.withString).toList(),
            readsFrom: {_database.catalogBarcodes},
          )
          .get();
      candidates.removeAll(existing.map((row) => row.read<String>('value')));
      codes.addAll(candidates);
    }
    if (codes.length != count) {
      throw const CatalogException(CatalogErrorCode.duplicateBarcode);
    }
    return codes.toList(growable: false);
  }

  @override
  Future<List<CatalogItem>> generateMissingLabelCodes(
    List<String> ids, {
    required String deviceId,
    required int timestampUtcMs,
  }) => _database.transaction(() async {
    _access.require(AccessAction.manageCatalog);
    final items = await loadLabelProducts(ids);
    final missing = items.where((item) => item.barcode == null).toList();
    final codes = await _unusedInternalBarcodes(missing.length);
    for (var index = 0; index < missing.length; index++) {
      final item = missing[index];
      final code = codes[index];
      final updated =
          await (_database.update(_database.catalogProducts)..where(
                (row) =>
                    row.id.equals(item.id) &
                    row.rowVersion.equals(item.rowVersion) &
                    row.deletedAt.isNull() &
                    row.isActive.equals(true),
              ))
              .write(
                CatalogProductsCompanion(
                  updatedAt: Value(timestampUtcMs),
                  deviceId: Value(deviceId),
                  rowVersion: Value(item.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      await _insertBarcode(
        item.id,
        code,
        deviceId,
        timestampUtcMs,
        historicalChecked: true,
      );
    }
    return loadLabelProducts(ids);
  });

  static void _validateCost(CatalogItem item) {
    final cost = item.cost;
    if (cost != null &&
        (cost.minorUnits < 0 || cost.currency != item.price.currency)) {
      throw const CatalogException(CatalogErrorCode.invalidCost);
    }
  }

  @override
  Future<void> archiveItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      final existing = await (_database.select(
        _database.catalogProducts,
      )..where((row) => row.id.equals(item.id))).getSingleOrNull();
      if (existing != null && existing.reservedSteps > 0) {
        throw const CatalogException(CatalogErrorCode.stockReserved);
      }
      // Keep this tombstone distinct from previously retired barcodes even
      // when two edits happen in the same clock millisecond.
      final previous = await _database
          .customSelect(
            'SELECT COALESCE(MAX(deleted_at), -1) AS latest '
            'FROM catalog_barcodes WHERE product_id = ?',
            variables: [Variable.withString(item.id)],
          )
          .getSingle();
      final lastBarcodeDeletion = previous.read<int>('latest');
      final archiveAt = timestampUtcMs <= lastBarcodeDeletion
          ? lastBarcodeDeletion + 1
          : timestampUtcMs;
      final updated =
          await (_database.update(_database.catalogProducts)..where(
                (row) =>
                    row.id.equals(item.id) &
                    row.deletedAt.isNull() &
                    row.rowVersion.equals(item.rowVersion) &
                    row.reservedSteps.equals(0),
              ))
              .write(
                CatalogProductsCompanion(
                  deletedAt: Value(archiveAt),
                  updatedAt: Value(archiveAt),
                  deviceId: Value(deviceId),
                  rowVersion: Value(item.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      // Preserve archived barcode rows, but release their active uniqueness.
      // Restoring checks availability before reactivating the exact old codes.
      await _database.customUpdate(
        'UPDATE catalog_barcodes SET deleted_at = ?, updated_at = ?, '
        'device_id = ?, row_version = row_version + 1 '
        'WHERE product_id = ? AND deleted_at IS NULL',
        variables: [
          Variable.withInt(archiveAt),
          Variable.withInt(archiveAt),
          Variable.withString(deviceId),
          Variable.withString(item.id),
        ],
        updates: {_database.catalogBarcodes},
      );
    });
  }

  @override
  Future<void> archiveItems(
    List<CatalogItem> items, {
    required String deviceId,
    required int timestampUtcMs,
  }) => _database.transaction(() async {
    _access.require(AccessAction.manageCatalog);
    await requireCurrencyEpoch(_database, _currencyEpoch);
    if (items.isEmpty ||
        items.length > 100 ||
        items.map((item) => item.id).toSet().length != items.length) {
      throw ArgumentError('Invalid catalog selection');
    }
    for (final item in items) {
      await archiveItem(
        item,
        deviceId: deviceId,
        timestampUtcMs: timestampUtcMs,
      );
    }
  });

  @override
  Future<void> archiveMatching(
    CatalogPageQuery query, {
    required int expectedCount,
    required int expectedRevision,
    required String deviceId,
    required int timestampUtcMs,
  }) => _database.transaction(() async {
    _access.require(AccessAction.manageCatalog);
    await requireCurrencyEpoch(_database, _currencyEpoch);
    if (query.scope == CatalogPageScope.archived || expectedCount < 1) {
      throw ArgumentError('Invalid catalog selection');
    }
    final predicate = _pagePredicate(query);
    final selection = await _database
        .customSelect(
          'SELECT COUNT(*) AS total, COALESCE(MAX(p.reserved_steps), 0) AS reserved, '
          '(SELECT revision FROM catalog_selection_revision) AS revision '
          'FROM catalog_products p WHERE ${predicate.sql}',
          variables: predicate.variables,
        )
        .getSingle();
    if (selection.read<int>('total') != expectedCount ||
        selection.read<int>('revision') != expectedRevision) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    if (selection.read<int>('reserved') > 0) {
      throw const CatalogException(CatalogErrorCode.stockReserved);
    }
    // Use a globally unused tombstone timestamp so the following barcode
    // update cannot accidentally modify a previous archived product.
    final latest = await _database
        .customSelect(
          'SELECT MAX(COALESCE((SELECT MAX(deleted_at) FROM catalog_products), -1), '
          'COALESCE((SELECT MAX(deleted_at) FROM catalog_barcodes), -1)) AS latest',
        )
        .getSingle();
    final previous = latest.read<int>('latest');
    final stamp = timestampUtcMs > previous ? timestampUtcMs : previous + 1;
    final changed = await _database.customUpdate(
      'UPDATE catalog_products SET deleted_at = ?, updated_at = ?, device_id = ?, '
      'row_version = row_version + 1 WHERE id IN '
      '(SELECT p.id FROM catalog_products p WHERE ${predicate.sql})',
      variables: [
        Variable.withInt(stamp),
        Variable.withInt(stamp),
        Variable.withString(deviceId),
        ...predicate.variables,
      ],
      updates: {_database.catalogProducts},
    );
    if (changed != expectedCount) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    await _database.customUpdate(
      'UPDATE catalog_barcodes SET deleted_at = ?, updated_at = ?, device_id = ?, '
      'row_version = row_version + 1 WHERE deleted_at IS NULL AND product_id IN '
      '(SELECT id FROM catalog_products WHERE deleted_at = ?)',
      variables: [
        Variable.withInt(stamp),
        Variable.withInt(stamp),
        Variable.withString(deviceId),
        Variable.withInt(stamp),
      ],
      updates: {_database.catalogBarcodes},
    );
  });

  @override
  Future<void> restoreItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
    bool withoutBarcode = false,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      final stored =
          await (_database.select(_database.catalogProducts)..where(
                (row) =>
                    row.id.equals(item.id) &
                    row.deletedAt.isNotNull() &
                    row.rowVersion.equals(item.rowVersion),
              ))
              .getSingleOrNull();
      if (stored == null || stored.deletedAt == null) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      await _requireActiveCategory(stored.categoryId);
      // Only barcodes archived by this deletion are candidates for restore;
      // earlier edited-out barcodes remain tombstoned.
      final archivedCodes =
          await (_database.select(_database.catalogBarcodes)..where(
                (code) =>
                    code.productId.equals(item.id) &
                    code.deletedAt.equals(stored.deletedAt!),
              ))
              .get();
      if (!withoutBarcode) {
        // The current catalog supports one active barcode per product. If
        // historical timestamps collide, do not resurrect extra old codes.
        if (archivedCodes.length > 1) {
          throw const CatalogException(CatalogErrorCode.staleRecord);
        }
        for (final code in archivedCodes) {
          await _requireAvailableBarcode(
            code.value,
            excludingProductId: item.id,
          );
        }
      }
      final updated =
          await (_database.update(_database.catalogProducts)..where(
                (row) =>
                    row.id.equals(item.id) &
                    row.deletedAt.equals(stored.deletedAt!) &
                    row.rowVersion.equals(item.rowVersion),
              ))
              .write(
                CatalogProductsCompanion(
                  deletedAt: const Value<int?>(null),
                  updatedAt: Value(timestampUtcMs),
                  deviceId: Value(deviceId),
                  rowVersion: Value(item.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      if (!withoutBarcode) {
        for (final code in archivedCodes) {
          final restored =
              await (_database.update(_database.catalogBarcodes)..where(
                    (row) =>
                        row.id.equals(code.id) &
                        row.deletedAt.equals(stored.deletedAt!) &
                        row.rowVersion.equals(code.rowVersion),
                  ))
                  .write(
                    CatalogBarcodesCompanion(
                      deletedAt: const Value<int?>(null),
                      updatedAt: Value(timestampUtcMs),
                      deviceId: Value(deviceId),
                      rowVersion: Value(code.rowVersion + 1),
                    ),
                  );
          if (restored != 1) {
            throw const CatalogException(CatalogErrorCode.staleRecord);
          }
        }
      }
    });
  }

  @override
  Future<void> archiveCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
    bool unassignProducts = false,
    int? expectedLinkedProducts,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      final linkedProducts = await countProductsInCategory(category.id);
      if (expectedLinkedProducts != null &&
          expectedLinkedProducts != linkedProducts) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      if (linkedProducts > 0 && !unassignProducts) {
        throw const CatalogException(CatalogErrorCode.categoryHasProducts);
      }
      final updated =
          await (_database.update(_database.catalogCategories)..where(
                (row) =>
                    row.id.equals(category.id) &
                    row.deletedAt.isNull() &
                    row.rowVersion.equals(category.rowVersion),
              ))
              .write(
                CatalogCategoriesCompanion(
                  deletedAt: Value(timestampUtcMs),
                  updatedAt: Value(timestampUtcMs),
                  deviceId: Value(deviceId),
                  rowVersion: Value(category.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      if (linkedProducts > 0) {
        // Unassignment is a separate explicit choice from the confirmation UI.
        // Every live product version is advanced to invalidate stale editors.
        final moved = await _database.customUpdate(
          'UPDATE catalog_products SET category_id = NULL, '
          'updated_at = ?, device_id = ?, row_version = row_version + 1 '
          'WHERE category_id = ? AND deleted_at IS NULL',
          variables: [
            Variable.withInt(timestampUtcMs),
            Variable.withString(deviceId),
            Variable.withString(category.id),
          ],
          updates: {_database.catalogProducts},
        );
        if (moved != linkedProducts) {
          throw const CatalogException(CatalogErrorCode.staleRecord);
        }
      }
    });
  }

  @override
  Future<void> restoreCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      final duplicate = await _database
          .customSelect(
            'SELECT id FROM catalog_categories WHERE lower(name) = lower(?) '
            'AND deleted_at IS NULL AND id != ? LIMIT 1',
            variables: [
              Variable.withString(category.name),
              Variable.withString(category.id),
            ],
          )
          .getSingleOrNull();
      if (duplicate != null) {
        throw const CatalogException(CatalogErrorCode.invalidCategory);
      }
      final updated =
          await (_database.update(_database.catalogCategories)..where(
                (row) =>
                    row.id.equals(category.id) &
                    row.deletedAt.isNotNull() &
                    row.rowVersion.equals(category.rowVersion),
              ))
              .write(
                CatalogCategoriesCompanion(
                  deletedAt: const Value<int?>(null),
                  updatedAt: Value(timestampUtcMs),
                  deviceId: Value(deviceId),
                  rowVersion: Value(category.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
    });
  }

  @override
  Future<void> insertItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      _validateCost(item);
      if (item.price.minorUnits < 0) {
        throw const CatalogException(CatalogErrorCode.invalidPrice);
      }
      if (!StockQuantity.valid(item.stockSteps, item.unit)) {
        throw const CatalogException(CatalogErrorCode.invalidStock);
      }
      await _requireActiveCategory(item.categoryId);
      await _requireAvailableBarcode(item.barcode);
      await _database
          .into(_database.catalogProducts)
          .insert(
            CatalogProductsCompanion.insert(
              id: item.id,
              name: item.name,
              categoryId: Value(item.categoryId),
              priceMinor: item.price.minorUnits,
              costMinor: Value(item.cost?.minorUnits),
              currencyCode: item.price.currency.code,
              currencyFractionDigits: item.price.currency.fractionDigits,
              unitCode: Value(item.unit.code),
              imagePath: Value(item.imagePath),
              stockSteps: Value(item.stockSteps),
              isActive: Value(item.isActive),
              deviceId: deviceId,
              createdAt: timestampUtcMs,
              updatedAt: timestampUtcMs,
              rowVersion: 1,
            ),
          );
      if (item.barcode case final barcode?) {
        await _insertBarcode(item.id, barcode, deviceId, timestampUtcMs);
      }
    });
  }

  @override
  Future<void> updateItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      _validateCost(item);
      if (item.price.minorUnits < 0) {
        throw const CatalogException(CatalogErrorCode.invalidPrice);
      }
      await _requireActiveCategory(item.categoryId);
      await _requireAvailableBarcode(item.barcode, excludingProductId: item.id);
      final current = await (_database.select(
        _database.catalogProducts,
      )..where((row) => row.id.equals(item.id))).getSingleOrNull();
      if (current == null ||
          current.rowVersion != item.rowVersion ||
          current.deletedAt != null) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      if (!StockQuantity.valid(item.stockSteps, item.unit)) {
        throw const CatalogException(CatalogErrorCode.invalidStock);
      }
      if (current.unitCode != item.unit.code && current.stockSteps != 0) {
        throw const CatalogException(CatalogErrorCode.stockUnitChange);
      }
      if (item.stockSteps < current.reservedSteps) {
        throw const CatalogException(CatalogErrorCode.stockReserved);
      }
      final updated =
          await (_database.update(_database.catalogProducts)..where(
                (product) =>
                    product.id.equals(item.id) &
                    product.deletedAt.isNull() &
                    product.rowVersion.equals(item.rowVersion),
              ))
              .write(
                CatalogProductsCompanion(
                  name: Value(item.name),
                  categoryId: Value(item.categoryId),
                  priceMinor: Value(item.price.minorUnits),
                  costMinor: Value(item.cost?.minorUnits),
                  currencyCode: Value(item.price.currency.code),
                  currencyFractionDigits: Value(
                    item.price.currency.fractionDigits,
                  ),
                  unitCode: Value(item.unit.code),
                  imagePath: Value(item.imagePath),
                  stockSteps: Value(item.stockSteps),
                  isActive: Value(item.isActive),
                  deviceId: Value(deviceId),
                  updatedAt: Value(timestampUtcMs),
                  rowVersion: Value(item.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }

      final oldBarcodes =
          await (_database.select(_database.catalogBarcodes)..where(
                (code) =>
                    code.productId.equals(item.id) & code.deletedAt.isNull(),
              ))
              .get();
      if (oldBarcodes.length == 1 && oldBarcodes.single.value == item.barcode) {
        return;
      }
      for (final oldCode in oldBarcodes) {
        await (_database.update(
          _database.catalogBarcodes,
        )..where((code) => code.id.equals(oldCode.id))).write(
          CatalogBarcodesCompanion(
            deletedAt: Value(timestampUtcMs),
            updatedAt: Value(timestampUtcMs),
            rowVersion: Value(oldCode.rowVersion + 1),
          ),
        );
      }
      if (item.barcode case final barcode?) {
        await _insertBarcode(item.id, barcode, deviceId, timestampUtcMs);
      }
    });
  }

  @override
  Future<void> insertCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      final existing = await _database
          .customSelect(
            'SELECT id FROM catalog_categories '
            'WHERE lower(name) = lower(?) AND deleted_at IS NULL LIMIT 1',
            variables: [Variable.withString(category.name)],
          )
          .getSingleOrNull();
      if (existing != null) {
        throw const CatalogException(CatalogErrorCode.invalidCategory);
      }
      await _database
          .into(_database.catalogCategories)
          .insert(
            CatalogCategoriesCompanion.insert(
              id: category.id,
              name: category.name,
              deviceId: deviceId,
              createdAt: timestampUtcMs,
              updatedAt: timestampUtcMs,
              rowVersion: 1,
            ),
          );
    });
  }

  @override
  Future<void> updateCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.manageCatalog);
    await _database.transaction(() async {
      _access.require(AccessAction.manageCatalog);
      await requireCurrencyEpoch(_database, _currencyEpoch);
      // Enforce uniqueness even if two editors attempt the same name.
      final duplicate = await _database
          .customSelect(
            'SELECT id FROM catalog_categories '
            'WHERE lower(name) = lower(?) AND deleted_at IS NULL AND id != ? LIMIT 1',
            variables: [
              Variable.withString(category.name),
              Variable.withString(category.id),
            ],
          )
          .getSingleOrNull();
      if (duplicate != null) {
        throw const CatalogException(CatalogErrorCode.invalidCategory);
      }
      final count =
          await (_database.update(_database.catalogCategories)..where(
                (row) =>
                    row.id.equals(category.id) &
                    row.deletedAt.isNull() &
                    row.rowVersion.equals(category.rowVersion),
              ))
              .write(
                CatalogCategoriesCompanion(
                  name: Value(category.name),
                  updatedAt: Value(timestampUtcMs),
                  deviceId: Value(deviceId),
                  rowVersion: Value(category.rowVersion + 1),
                ),
              );
      if (count != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
    });
  }

  Future<void> _requireActiveCategory(String? categoryId) async {
    if (categoryId == null) return;
    final exists =
        await (_database.select(_database.catalogCategories)..where(
              (category) =>
                  category.id.equals(categoryId) & category.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (exists == null) {
      throw const CatalogException(CatalogErrorCode.invalidCategory);
    }
  }

  Future<void> _requireAvailableBarcode(
    String? barcode, {
    String? excludingProductId,
  }) async {
    if (barcode == null) return;
    final existing =
        await (_database.select(_database.catalogBarcodes)..where(
              (code) => code.value.equals(barcode) & code.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (existing != null && existing.productId != excludingProductId) {
      throw const CatalogException(CatalogErrorCode.duplicateBarcode);
    }
  }

  Future<void> _insertBarcode(
    String productId,
    String barcode,
    String deviceId,
    int timestampUtcMs, {
    bool historicalChecked = false,
  }) async {
    // Reserve the internal namespace across active and retired labels. A
    // previously printed internal code must not silently identify another item.
    if (!historicalChecked &&
        isInternalBarcode(barcode) &&
        await _barcodeWasUsed(barcode)) {
      throw const CatalogException(CatalogErrorCode.duplicateBarcode);
    }
    await _database
        .into(_database.catalogBarcodes)
        .insert(
          CatalogBarcodesCompanion.insert(
            id: _ids.next(),
            productId: productId,
            value: barcode,
            symbology: catalogBarcodeKind(barcode).storageCode,
            deviceId: deviceId,
            createdAt: timestampUtcMs,
            updatedAt: timestampUtcMs,
            rowVersion: 1,
          ),
        );
  }
}
