import '../domain/catalog_models.dart';

/// Selection is deliberately ephemeral. A matching-all operation retains only
/// the revision and count, never the entire catalog.
final class ProductManagementSelection {
  final Map<String, CatalogItem> _items = {};
  int? _revision;
  int _count = 0;

  int? get revision => _revision;
  bool get allSelected => _revision != null;
  int get count => allSelected ? _count : _items.length;
  List<CatalogItem> get items => List<CatalogItem>.of(_items.values);

  bool contains(String id) => allSelected || _items.containsKey(id);
  bool pageSelected(CatalogPage page) =>
      page.items.isNotEmpty &&
      page.items.every((item) => _items.containsKey(item.id));

  void clear() {
    _items.clear();
    _revision = null;
    _count = 0;
  }

  void togglePage(CatalogPage page) {
    final wasSelected = allSelected || pageSelected(page);
    clear();
    if (!wasSelected) {
      _items.addEntries(page.items.map((item) => MapEntry(item.id, item)));
    }
  }

  void selectAll(CatalogPage page) {
    clear();
    _revision = page.revision;
    _count = page.total;
  }

  void toggle(CatalogItem item) {
    if (allSelected) return;
    if (_items.containsKey(item.id)) {
      _items.remove(item.id);
    } else {
      _items[item.id] = item;
    }
  }
}
