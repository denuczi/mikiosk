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

/// Converts domain commands to versioned SQLite writes. Product and barcode
/// changes share one transaction; a conflicting barcode never creates a
/// partially persisted product.
final class DriftCatalogRepository
    implements CatalogRepository, BarcodeLabelRepository {
  const DriftCatalogRepository(
    this._database,
    this._ids, {
    this._currencyEpoch = 0,
    required this._access,
  });
  final CommercialAccess _access;
  final int _currencyEpoch;

  DriftCatalogRepository forCurrencyEpoch(int epoch) => DriftCatalogRepository(
    _database,
    _ids,
    currencyEpoch: epoch,
    access: _access,
  );

  final AppDatabase _database;
  final IdGenerator _ids;

  /// SQLite owns search, category filters and pagination, keeping UI memory
  /// bounded independently of the total number of stored products.
  @override
  Stream<CatalogPage> watchPage(CatalogPageQuery query) {
    final action = query.scope == CatalogPageScope.archived
        ? AccessAction.manageCatalog
        : AccessAction.readCatalog;
    _access.require(action);
    return _pageSelection(query).watch().map((rows) {
      _access.require(action);
      return _mapPage(rows);
    });
  }

  Future<CatalogPage> readPage(CatalogPageQuery query) async {
    final action = query.scope == CatalogPageScope.archived
        ? AccessAction.manageCatalog
        : AccessAction.readCatalog;
    _access.require(action);
    final rows = await _pageSelection(query).get();
    _access.require(action);
    return _mapPage(rows);
  }

  /// Use for subsequent pages of a bounded export/bulk operation that already
  /// counted the same filter inside its enclosing read transaction.
  Future<List<CatalogItem>> readPageItems(CatalogPageQuery query) async {
    final action = query.scope == CatalogPageScope.archived
        ? AccessAction.manageCatalog
        : AccessAction.readCatalog;
    _access.require(action);
    final rows = await _pageSelection(query, includeMetadata: false).get();
    _access.require(action);
    return List<CatalogItem>.unmodifiable(rows.map(_pageItem));
  }

  Selectable<QueryRow> _pageSelection(
    CatalogPageQuery query, {
    bool includeMetadata = true,
  }) {
    if (query.offset < 0 || query.limit < 1 || query.limit > 100) {
      throw RangeError('Invalid catalog page offset or limit');
    }
    final predicate = _pagePredicate(query);
    final archived = query.scope == CatalogPageScope.archived;
    final barcodeJoin = archived
        ? 'b.product_id = p.id AND b.deleted_at = p.deleted_at'
        : 'b.product_id = p.id AND b.deleted_at IS NULL';
    final pageSql =
        'SELECT p.id, p.name, p.category_id, p.price_minor, p.cost_minor, '
        'p.currency_code, p.currency_fraction_digits, p.unit_code, '
        'p.image_path, p.is_active, p.row_version, p.stock_steps, '
        'p.reserved_steps, b.value AS barcode '
        'FROM catalog_products p LEFT JOIN catalog_barcodes b ON $barcodeJoin '
        'WHERE ${predicate.sql} '
        'ORDER BY p.name COLLATE NOCASE ASC, p.id ASC LIMIT ? OFFSET ?';
    // Preserve the exact count, revision and page in one SQLite snapshot for
    // interactive pages, including empty results. Batch readers already know
    // the total and need only the bounded page on subsequent calls.
    final sql = includeMetadata
        ? 'SELECT meta.total, meta.revision, page.* FROM ('
              'SELECT COUNT(*) AS total, '
              '(SELECT revision FROM catalog_selection_revision) AS revision '
              'FROM catalog_products p WHERE ${predicate.sql}'
              ') meta LEFT JOIN ($pageSql) page ON 1 = 1 '
              'ORDER BY page.name COLLATE NOCASE ASC, page.id ASC'
        : pageSql;
    return _database.customSelect(
      sql,
      variables: [
        if (includeMetadata) ...predicate.variables,
        ...predicate.variables,
        Variable.withInt(query.limit),
        Variable.withInt(query.offset),
      ],
      readsFrom: {_database.catalogProducts, _database.catalogBarcodes},
    );
  }

  CatalogPage _mapPage(List<QueryRow> rows) {
    _access.require(AccessAction.readCatalog);
    return CatalogPage(
      items: List<CatalogItem>.unmodifiable(
        rows
            .where((row) => row.readNullable<String>('id') != null)
            .map(_pageItem),
      ),
      total: rows.first.read<int>('total'),
      revision: rows.first.read<int>('revision'),
    );
  }

  @override
  Future<CatalogItem?> findSellableByBarcode(String barcode) async {
    _access.require(AccessAction.readCatalog);
    if (barcode.isEmpty) return null;
    final rows = await _database
        .customSelect(
          'SELECT p.id, p.name, p.category_id, p.price_minor, p.cost_minor, '
          'p.currency_code, p.currency_fraction_digits, p.unit_code, '
          'p.image_path, p.is_active, p.row_version, p.stock_steps, p.reserved_steps, b.value AS barcode '
          'FROM catalog_barcodes b '
          'JOIN catalog_products p ON p.id = b.product_id '
          'WHERE b.value = ? AND b.deleted_at IS NULL '
          'AND p.deleted_at IS NULL AND p.is_active = 1 LIMIT 1',
          variables: [Variable.withString(barcode)],
          readsFrom: {_database.catalogProducts, _database.catalogBarcodes},
        )
        .get();
    return rows.isEmpty ? null : _pageItem(rows.first);
  }

  @override
  Future<CatalogItem?> findSellableById(String productId) async {
    _access.require(AccessAction.readCatalog);
    final row = await _database
        .customSelect(
          'SELECT p.id, p.name, p.category_id, p.price_minor, p.cost_minor, '
          'p.currency_code, p.currency_fraction_digits, p.unit_code, '
          'p.image_path, p.is_active, p.row_version, p.stock_steps, p.reserved_steps, b.value AS barcode '
          'FROM catalog_products p '
          'LEFT JOIN catalog_barcodes b ON b.product_id = p.id '
          'AND b.deleted_at IS NULL '
          'WHERE p.id = ? AND p.deleted_at IS NULL AND p.is_active = 1 LIMIT 1',
          variables: [Variable.withString(productId)],
          readsFrom: {_database.catalogProducts, _database.catalogBarcodes},
        )
        .getSingleOrNull();
    return row == null ? null : _pageItem(row);
  }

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

  ({String sql, List<Variable<Object>> variables}) _pagePredicate(
    CatalogPageQuery query,
  ) {
    final clauses = <String>[];
    final variables = <Variable<Object>>[];
    switch (query.scope) {
      case CatalogPageScope.archived:
        clauses.add('p.deleted_at IS NOT NULL');
      case CatalogPageScope.sellable:
      case CatalogPageScope.active:
        clauses.add('p.deleted_at IS NULL AND p.is_active = 1');
      case CatalogPageScope.inactive:
        clauses.add('p.deleted_at IS NULL AND p.is_active = 0');
      case CatalogPageScope.outOfStock:
        clauses.add(
          'p.deleted_at IS NULL AND p.is_active = 1 AND p.stock_steps = p.reserved_steps',
        );
      case CatalogPageScope.live:
        clauses.add('p.deleted_at IS NULL');
    }
    if (query.categoryId case final id?) {
      clauses.add('p.category_id = ?');
      variables.add(Variable.withString(id));
    }
    final search = query.search.trim();
    if (search.isNotEmpty) {
      // Escaping LIKE metacharacters prevents literal user searches such as
      // '%' or '_' from matching arbitrary entries.
      final escaped = search
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      final pattern = '%$escaped%';
      // Live barcode matches are independent of the outer product. SQLite can
      // evaluate the set once rather than probing the barcode table per row.
      // Archived products still need the exact matching tombstone timestamp.
      final archived = query.scope == CatalogPageScope.archived;
      final barcodeDeletion = archived
          ? 'bs.deleted_at = p.deleted_at'
          : 'bs.deleted_at IS NULL';
      // A category filter can already narrow the product set substantially.
      // In that case the existing product/barcode index is cheaper than
      // scanning every live barcode to build the matching set.
      final barcodePredicate = archived || query.categoryId != null
          ? 'EXISTS (SELECT 1 FROM catalog_barcodes bs '
                'WHERE bs.product_id = p.id AND $barcodeDeletion '
                r"AND bs.value LIKE ? ESCAPE '\' COLLATE NOCASE)"
          : 'p.id IN (SELECT bs.product_id FROM catalog_barcodes bs '
                'WHERE bs.deleted_at IS NULL '
                r"AND bs.value LIKE ? ESCAPE '\' COLLATE NOCASE)";
      clauses.add(
        '('
        r"p.name LIKE ? ESCAPE '\' COLLATE NOCASE OR "
        '$barcodePredicate)',
      );
      variables.add(Variable.withString(pattern));
      variables.add(Variable.withString(pattern));
    }
    return (sql: clauses.join(' AND '), variables: variables);
  }

  CatalogItem _pageItem(QueryRow row) => CatalogItem(
    id: row.read<String>('id'),
    name: row.read<String>('name'),
    categoryId: row.readNullable<String>('category_id'),
    price: Money(
      row.read<int>('price_minor'),
      Currency(
        row.read<String>('currency_code'),
        row.read<int>('currency_fraction_digits'),
      ),
    ),
    cost: !_access.allows(AccessAction.readProfitability)
        ? null
        : _cost(
            row.readNullable<int>('cost_minor'),
            row.read<String>('currency_code'),
            row.read<int>('currency_fraction_digits'),
          ),
    barcode: row.readNullable<String>('barcode'),
    isActive: row.read<bool>('is_active'),
    rowVersion: row.read<int>('row_version'),
    unit: QuantityUnit.fromCode(row.read<String>('unit_code')),
    imagePath: row.readNullable<String>('image_path'),
    stockSteps: row.read<int>('stock_steps'),
    reservedSteps: row.read<int>('reserved_steps'),
  );

  static Money? _cost(int? minor, String code, int digits) =>
      minor == null ? null : Money(minor, Currency(code, digits));

  @override
  Future<List<ProductCostEntry>> costHistory(
    String productId, {
    int? beforeId,
    int limit = 30,
  }) async {
    _access.require(AccessAction.readProfitability);
    if (limit < 1 || limit > 100 || (beforeId != null && beforeId < 1)) {
      throw RangeError('Invalid cost history page');
    }
    final query = _database.select(_database.productCostRecords)
      ..where(
        (row) =>
            row.productId.equals(productId) &
            (beforeId == null
                ? const Constant(true)
                : row.id.isSmallerThanValue(beforeId)),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.id)])
      ..limit(limit);
    final rows = await query.get();
    return List.unmodifiable([
      for (final row in rows)
        (
          id: row.id,
          cost: !_access.allows(AccessAction.readProfitability)
              ? null
              : _cost(
                  row.costMinor,
                  row.currencyCode,
                  row.currencyFractionDigits,
                ),
          unit: QuantityUnit.fromCode(row.unitCode),
          recordedAtUtcMs: row.recordedAt,
        ),
    ]);
  }

  @override
  Future<List<ProductPriceEntry>> priceHistory(
    String productId, {
    int? beforeId,
    int limit = 30,
  }) async {
    _access.require(AccessAction.readProfitability);
    if (limit < 1 || limit > 100 || (beforeId != null && beforeId < 1)) {
      throw RangeError('Invalid price history page');
    }
    final query = _database.select(_database.productPriceRecords)
      ..where(
        (row) =>
            row.productId.equals(productId) &
            (beforeId == null
                ? const Constant(true)
                : row.id.isSmallerThanValue(beforeId)),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.id)])
      ..limit(limit);
    final rows = await query.get();
    return List.unmodifiable([
      for (final row in rows)
        (
          id: row.id,
          price: Money(
            row.priceMinor,
            Currency(row.currencyCode, row.currencyFractionDigits),
          ),
          unit: QuantityUnit.fromCode(row.unitCode),
          recordedAtUtcMs: row.recordedAt,
          isBaseline: row.isBaseline,
        ),
    ]);
  }

  static void _validateCost(CatalogItem item) {
    final cost = item.cost;
    if (cost != null &&
        (cost.minorUnits < 0 || cost.currency != item.price.currency)) {
      throw const CatalogException(CatalogErrorCode.invalidCost);
    }
  }

  @override
  Stream<List<CatalogItem>> watchItems() {
    _access.require(AccessAction.readCatalog);
    return _watchProducts(archived: false);
  }

  @override
  Stream<List<CatalogItem>> watchArchivedItems() {
    _access.require(AccessAction.manageCatalog);
    return _watchProducts(archived: true);
  }

  Stream<List<CatalogItem>> _watchProducts({required bool archived}) {
    final query = _database.select(_database.catalogProducts).join([
      leftOuterJoin(
        _database.catalogBarcodes,
        _database.catalogBarcodes.productId.equalsExp(
              _database.catalogProducts.id,
            ) &
            (archived
                ? _database.catalogBarcodes.deletedAt.equalsExp(
                    _database.catalogProducts.deletedAt,
                  )
                : _database.catalogBarcodes.deletedAt.isNull()),
      ),
    ]);
    query.where(
      archived
          ? _database.catalogProducts.deletedAt.isNotNull()
          : _database.catalogProducts.deletedAt.isNull(),
    );
    query.orderBy([OrderingTerm.asc(_database.catalogProducts.name)]);
    return query.watch().map((rows) {
      _access.require(
        archived ? AccessAction.manageCatalog : AccessAction.readCatalog,
      );
      final items = <String, CatalogItem>{};
      for (final row in rows) {
        final product = row.readTable(_database.catalogProducts);
        final barcode = row.readTableOrNull(_database.catalogBarcodes);
        items.putIfAbsent(
          product.id,
          () => CatalogItem(
            id: product.id,
            name: product.name,
            price: Money(
              product.priceMinor,
              Currency(product.currencyCode, product.currencyFractionDigits),
            ),
            cost: !_access.allows(AccessAction.readProfitability)
                ? null
                : _cost(
                    product.costMinor,
                    product.currencyCode,
                    product.currencyFractionDigits,
                  ),
            categoryId: product.categoryId,
            barcode: barcode?.value,
            isActive: product.isActive,
            rowVersion: product.rowVersion,
            unit: QuantityUnit.fromCode(product.unitCode),
            imagePath: product.imagePath,
            stockSteps: product.stockSteps,
            reservedSteps: product.reservedSteps,
          ),
        );
      }
      return List.unmodifiable(items.values);
    });
  }

  @override
  Stream<List<ProductCategory>> watchCategories() {
    _access.require(AccessAction.readCatalog);
    final query = _database.select(_database.catalogCategories)
      ..where((category) => category.deletedAt.isNull())
      ..orderBy([(category) => OrderingTerm.asc(category.name)]);
    return query.watch().map(
      (rows) => List.unmodifiable(
        rows.map(
          (row) => ProductCategory(
            id: row.id,
            name: row.name,
            rowVersion: row.rowVersion,
          ),
        ),
      ),
    );
  }

  @override
  Stream<List<ProductCategory>> watchArchivedCategories() {
    _access.require(AccessAction.manageCatalog);
    final query = _database.select(_database.catalogCategories)
      ..where((category) => category.deletedAt.isNotNull())
      ..orderBy([(category) => OrderingTerm.asc(category.name)]);
    return query.watch().map(
      (rows) => List.unmodifiable(
        rows.map(
          (row) => ProductCategory(
            id: row.id,
            name: row.name,
            rowVersion: row.rowVersion,
          ),
        ),
      ),
    );
  }

  @override
  Stream<Map<String, int>> watchCategoryProductCounts() {
    _access.require(AccessAction.readCatalog);
    return _database
        .customSelect(
          'SELECT category_id, COUNT(*) AS total FROM catalog_products '
          'WHERE deleted_at IS NULL AND category_id IS NOT NULL '
          'GROUP BY category_id',
          readsFrom: {_database.catalogProducts},
        )
        .watch()
        .map(
          (rows) => Map.unmodifiable({
            for (final row in rows)
              row.read<String>('category_id'): row.read<int>('total'),
          }),
        );
  }

  @override
  Future<int> countProductsInCategory(String categoryId) async {
    _access.require(AccessAction.readCatalog);
    final row = await _database
        .customSelect(
          'SELECT COUNT(*) AS total FROM catalog_products '
          'WHERE category_id = ? AND deleted_at IS NULL',
          variables: [Variable.withString(categoryId)],
          readsFrom: {_database.catalogProducts},
        )
        .getSingle();
    return row.read<int>('total');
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
