part of 'document_sources.dart';

mixin _CatalogDocumentSources on _DocumentSourceContext {
  String _scope(CatalogPageScope scope) => switch (scope) {
    CatalogPageScope.live => l.pdfLiveProducts,
    CatalogPageScope.active || CatalogPageScope.sellable => l.customerActive,
    CatalogPageScope.inactive => l.inactive,
    CatalogPageScope.outOfStock => l.inventoryActiveOutOfStock,
    CatalogPageScope.archived => l.customerArchived,
  };

  Future<PdfContent> products(CatalogPageQuery filter, bool all) async {
    _checkpoint(AccessAction.exportBulkData);
    final repository = DriftCatalogRepository(
      db,
      const UuidV7Generator(),
      access: _access,
    );
    final scope = all && filter.scope != CatalogPageScope.archived
        ? CatalogPageScope.live
        : filter.scope;
    final search = all ? '' : filter.search;
    final category = all ? null : filter.categoryId;
    final names = {
      for (final row in await db.select(db.catalogCategories).get())
        row.id: row.name,
    };
    final rows = <List<Object>>[];
    final retail = <Currency, Money>{};
    final cost = <Currency, Money>{};
    var missing = 0;
    var total = 0;
    for (var offset = 0; ; offset += 100) {
      _checkpoint(AccessAction.exportBulkData);
      final query = CatalogPageQuery(
        scope: scope,
        search: search,
        categoryId: category,
        offset: offset,
        limit: 100,
      );
      final List<CatalogItem> items;
      if (offset == 0) {
        final page = await repository.readPage(query);
        total = page.total;
        _check(total);
        items = page.items;
      } else {
        items = await repository.readPageItems(query);
      }
      _checkpoint(AccessAction.exportBulkData);
      for (final p in items) {
        _check(rows.length + 1);
        final stockValue = p.stockSteps == 0
            ? Money(0, p.price.currency)
            : PricingMath.extendedPrice(
                p.price,
                ExactQuantity(p.stockSteps, p.unit),
              );
        retail.update(
          p.price.currency,
          (v) => v + stockValue,
          ifAbsent: () => stockValue,
        );
        final unitCost = p.cost;
        if (unitCost != null) {
          final value = p.stockSteps == 0
              ? Money(0, unitCost.currency)
              : PricingMath.extendedPrice(
                  unitCost,
                  ExactQuantity(p.stockSteps, p.unit),
                );
          cost.update(
            unitCost.currency,
            (v) => v + value,
            ifAbsent: () => value,
          );
        } else if (p.stockSteps > 0) {
          missing++;
        }
        rows.add([
          p.name,
          _optional(p.barcode),
          names[p.categoryId] ?? l.noCategory,
          scope == CatalogPageScope.archived
              ? l.customerArchived
              : (p.isActive ? l.customerActive : l.inactive),
          _qty(p.stockSteps, p.unit),
          _qty(p.reservedSteps, p.unit),
          DocumentValue(
            '${amount(p.price)} / ${p.unit == QuantityUnit.each ? l.inventoryUnitShort : p.unit.symbol}',
            p.price,
            unit: p.unit,
          ),
          amount(p.cost),
          amount(stockValue),
        ]);
      }
      if (offset + items.length >= total) {
        break;
      }
      if (items.isEmpty) {
        throw StateError('Catalog page changed');
      }
    }
    if (rows.length != total) {
      throw StateError('Catalog page changed');
    }
    return PdfContent(
      l.productsSection,
      [
        _metrics(l.reportInventory, [
          [l.pdfRecordCount, total],
          for (final value in retail.values)
            [l.reportRetailValue, amount(value)],
          for (final value in cost.values)
            [
              missing == 0 ? l.reportInventoryCost : l.reportPartialCostShort,
              amount(value),
            ],
          [l.reportStockMissingCost, missing],
        ]),
        PdfTableData(
          l.productsSection,
          [
            l.productName,
            l.pdfBarcode,
            l.expenseCategory,
            l.managementStatus,
            l.inventoryPhysical,
            l.inventoryReserved,
            l.pdfUnitPrice,
            l.productCost,
            l.reportRetailShort,
          ],
          rows,
          weights: [2.0, 1.15, 1.2, 0.95, 1.0, 1.0, 1.4, 1.35, 1.4],
          numeric: {4, 5, 6, 7, 8},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: [
        _scope(scope),
        if (search.isNotEmpty) '${l.pdfSearch}: $search',
        '${l.expenseCategory}: ${category == null ? l.productAllCategories : names[category] ?? l.noCategory}',
      ],
      notes: [l.pdfInventorySelection, if (missing > 0) l.reportCostPartial],
    );
  }

  Future<PdfContent> inventoryHistory(
    InventoryHistoryRepository repo,
    bool all, {
    String? productId,
    String? productName,
    String search = '',
    InventoryMovementKind? kind,
    int? fromUtcMs,
    int? untilUtcMs,
  }) async {
    _checkpoint(AccessAction.exportBulkData);
    final term = all ? '' : search;
    final type = all ? null : kind;
    final from = all ? null : fromUtcMs;
    final until = all ? null : untilUtcMs;
    final rows = <List<Object>>[];
    int? before;
    while (true) {
      _checkpoint(AccessAction.exportBulkData);
      final page = await repo.history(
        productId: productId,
        search: term,
        kind: type,
        fromUtcMs: from,
        untilUtcMs: until,
        beforeId: before,
        limit: 100,
      );
      _checkpoint(AccessAction.exportBulkData);
      for (final movement in page) {
        _check(rows.length + 1);
        rows.add([
          '#${movement.id}',
          date(movement.recordedAtUtcMs),
          movement.productName,
          inventoryKindLabel(l, movement.kind),
          _qty(movement.previousSteps, movement.unit),
          _qty(movement.resultingSteps, movement.unit),
          movement.kind == InventoryMovementKind.baseline
              ? DocumentValue(l.pdfUnknown, null, unit: movement.unit)
              : _qty(movement.deltaSteps, movement.unit),
          _optional(movement.reason),
          _optional(movement.saleId),
        ]);
      }
      if (page.length < 100) {
        break;
      }
      before = page.last.id;
    }
    return PdfContent(
      l.inventoryHistory,
      [
        _metrics(l.inventoryHistory, [
          [l.pdfRecordCount, rows.length],
        ]),
        PdfTableData(
          l.inventoryHistory,
          [
            l.pdfNumber,
            l.inventoryDateTime,
            l.productName,
            l.inventoryMovementType,
            l.inventoryPrevious,
            l.inventoryResult,
            l.xlsxStockChange,
            l.inventoryReason,
            l.pdfSaleId,
          ],
          rows,
          weights: [.65, 1.4, 1.8, 1.15, 1, 1, 1, 1.7, 1.4],
          numeric: {4, 5, 6},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: [
        ...dates(from, until),
        if (productId != null) '${l.productName}: ${productName ?? productId}',
        if (term.isNotEmpty) '${l.pdfSearch}: $term',
        type == null ? l.inventoryAllTypes : inventoryKindLabel(l, type),
      ],
      notes: [l.xlsxBaselineNote],
    );
  }
}
