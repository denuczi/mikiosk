import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

/// Independent UI fixture; does not open SQLite from a widget test.
Stream<CatalogPage> fixturePage(
  List<CatalogItem> products,
  CatalogPageQuery query,
) {
  final items =
      products.where((item) {
        switch (query.scope) {
          case CatalogPageScope.sellable:
          case CatalogPageScope.active:
            if (!item.isActive) {
              return false;
            }
          case CatalogPageScope.outOfStock:
            if (!item.isActive || item.availableSteps > 0) {
              return false;
            }
          case CatalogPageScope.inactive:
            if (item.isActive) {
              return false;
            }
          case CatalogPageScope.live:
            break;
          case CatalogPageScope.archived:
            return false;
        }
        if (query.categoryId != null && item.categoryId != query.categoryId) {
          return false;
        }
        final search = query.search.toLowerCase();
        return search.isEmpty ||
            item.name.toLowerCase().contains(search) ||
            (item.barcode?.toLowerCase().contains(search) ?? false);
      }).toList()..sort((a, b) {
        final result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return result == 0 ? a.id.compareTo(b.id) : result;
      });
  return Stream.value(
    CatalogPage(
      items: List<CatalogItem>.unmodifiable(
        items.skip(query.offset).take(query.limit),
      ),
      total: items.length,
    ),
  );
}

Future<CatalogItem?> fixtureStockLookup(
  List<CatalogItem> items,
  String id,
) async {
  for (final item in items) {
    if (item.id == id && item.isActive) return item;
  }
  return null;
}
