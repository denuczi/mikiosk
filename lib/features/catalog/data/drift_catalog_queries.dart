part of 'drift_catalog_repository.dart';

/// Read-side query and projection code shares the repository's access scope.
mixin _CatalogQueries on _CatalogReadContext {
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
    _access.require(AccessAction.readCatalog);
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
    _access.require(AccessAction.readCatalog);
    return row == null ? null : _pageItem(row);
  }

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
    _access.require(AccessAction.readProfitability);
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
    _access.require(AccessAction.readProfitability);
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
    _access.require(AccessAction.readCatalog);
    return row.read<int>('total');
  }
}
