import 'catalog_models.dart';
import 'product_cost_history.dart';

/// Catalog storage contract. No Flutter widgets or persistence types cross it.
abstract interface class CatalogRepository {
  /// Listen only to a bounded window. Filtering and counting run in SQLite.
  Stream<CatalogPage> watchPage(CatalogPageQuery query);

  /// Bounded, newest-first acquisition-cost history for a product.
  Future<List<ProductCostEntry>> costHistory(
    String productId, {
    int? beforeId,
    int limit = 30,
  });

  /// Bounded, newest-first selling-price history.
  Future<List<ProductPriceEntry>> priceHistory(
    String productId, {
    int? beforeId,
    int limit = 30,
  });

  /// Exact, indexed barcode lookup does not materialize the entire catalog.
  Future<CatalogItem?> findSellableByBarcode(String barcode);

  /// Look up the current sellable version only for an explicit repricing action.
  Future<CatalogItem?> findSellableById(String productId);

  /// Retained for compatibility with existing repository/domain tests.
  Stream<List<CatalogItem>> watchItems();

  /// Archived products are excluded from the sellable catalog.
  Stream<List<CatalogItem>> watchArchivedItems();

  Stream<List<ProductCategory>> watchCategories();

  Stream<List<ProductCategory>> watchArchivedCategories();

  /// Count all non-archived products, including inactive products.
  Future<int> countProductsInCategory(String categoryId);

  /// Aggregated SQLite counts avoid loading every product in category screens.
  Stream<Map<String, int>> watchCategoryProductCounts();

  /// The current row version is required to avoid deleting stale selections.
  Future<void> archiveItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  });

  /// Archive an explicit selection atomically, checking every row version.
  Future<void> archiveItems(
    List<CatalogItem> items, {
    required String deviceId,
    required int timestampUtcMs,
  });

  /// Archive all matching live products without loading the full catalog.
  /// Reject if the catalog changed since the operator viewed the selection.
  Future<void> archiveMatching(
    CatalogPageQuery query, {
    required int expectedCount,
    required int expectedRevision,
    required String deviceId,
    required int timestampUtcMs,
  });

  /// Reclaim the barcode only when it remains available; never lose data silently.
  Future<void> restoreItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
    bool withoutBarcode = false,
  });

  /// Archive a category, optionally unassigning its live products atomically.
  Future<void> archiveCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
    bool unassignProducts = false,
    int? expectedLinkedProducts,
  });

  Future<void> restoreCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> insertItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> updateItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  });

  /// Rename an existing category without changing its stable product references.
  Future<void> updateCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> insertCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  });
}
