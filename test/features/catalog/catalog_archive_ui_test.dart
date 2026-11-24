import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_commands.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/catalog/domain/catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/product_cost_history.dart';
import 'package:mikiosk/features/catalog/presentation/category_management_screen.dart';
import 'package:mikiosk/features/catalog/presentation/product_management_screen.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

// Widget tests use a deterministic repository with no SQLite or filesystem I/O.
// Database transactions, optimistic locking, and archive persistence are
// exercised independently by catalog_archive_repository_test.dart.
final class _CatalogFixture implements CatalogRepository {
  _CatalogFixture({
    List<CatalogItem> products = const [],
    List<ProductCategory> categories = const [],
  }) : _products = {for (final item in products) item.id: item},
       _categories = {for (final category in categories) category.id: category};

  final Map<String, CatalogItem> _products;
  final Map<String, CatalogItem> _deletedProducts = {};
  final Map<String, ProductCategory> _categories;
  final Map<String, ProductCategory> _deletedCategories = {};
  int _revision = 0;
  final _productChanges = StreamController<int>.broadcast(sync: true);
  final _categoryChanges = StreamController<int>.broadcast(sync: true);

  CatalogPage _page(CatalogPageQuery query) {
    final products = query.scope == CatalogPageScope.archived
        ? _deletedProducts.values
        : _products.values;
    final search = query.search.trim().toLowerCase();
    final matches =
        products.where((item) {
          switch (query.scope) {
            case CatalogPageScope.active:
            case CatalogPageScope.sellable:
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
            case CatalogPageScope.archived:
            case CatalogPageScope.live:
              break;
          }
          if (query.categoryId != null && item.categoryId != query.categoryId) {
            return false;
          }
          return search.isEmpty ||
              item.name.toLowerCase().contains(search) ||
              (item.barcode?.toLowerCase().contains(search) ?? false);
        }).toList()..sort((a, b) {
          final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return byName == 0 ? a.id.compareTo(b.id) : byName;
        });
    return CatalogPage(
      items: List<CatalogItem>.unmodifiable(
        matches.skip(query.offset).take(query.limit),
      ),
      total: matches.length,
      revision: _revision,
    );
  }

  @override
  Stream<CatalogPage> watchPage(CatalogPageQuery query) =>
      _observe(() => _page(query), _productChanges.stream);

  @override
  Future<List<ProductCostEntry>> costHistory(
    String productId, {
    int? beforeId,
    int limit = 30,
  }) async => const [];

  @override
  Future<List<ProductPriceEntry>> priceHistory(
    String productId, {
    int? beforeId,
    int limit = 30,
  }) async => const [];

  @override
  Future<CatalogItem?> findSellableById(String productId) async => null;

  @override
  Future<CatalogItem?> findSellableByBarcode(String barcode) async {
    for (final item in _products.values) {
      if (item.isActive && item.barcode == barcode) {
        return item;
      }
    }
    return null;
  }

  Stream<T> _observe<T>(T Function() current, Stream<int> changes) async* {
    yield current();
    yield* changes.map((_) => current());
  }

  @override
  Stream<List<CatalogItem>> watchItems() => _observe(
    () => List<CatalogItem>.unmodifiable(_products.values),
    _productChanges.stream,
  );

  @override
  Stream<List<CatalogItem>> watchArchivedItems() => _observe(
    () => List<CatalogItem>.unmodifiable(_deletedProducts.values),
    _productChanges.stream,
  );

  @override
  Stream<List<ProductCategory>> watchCategories() => _observe(
    () => List<ProductCategory>.unmodifiable(_categories.values),
    _categoryChanges.stream,
  );

  @override
  Stream<List<ProductCategory>> watchArchivedCategories() => _observe(
    () => List<ProductCategory>.unmodifiable(_deletedCategories.values),
    _categoryChanges.stream,
  );

  @override
  Stream<Map<String, int>> watchCategoryProductCounts() => _observe(() {
    final counts = <String, int>{};
    for (final product in _products.values) {
      final category = product.categoryId;
      if (category != null) {
        counts.update(category, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    return Map<String, int>.unmodifiable(counts);
  }, _productChanges.stream);

  @override
  Future<int> countProductsInCategory(String categoryId) async =>
      _products.values.where((item) => item.categoryId == categoryId).length;

  CatalogItem _copyProduct(
    CatalogItem item, {
    String? categoryId,
    bool replaceCategory = false,
    bool removeBarcode = false,
  }) => CatalogItem(
    id: item.id,
    name: item.name,
    price: item.price,
    categoryId: replaceCategory ? categoryId : item.categoryId,
    barcode: removeBarcode ? null : item.barcode,
    isActive: item.isActive,
    rowVersion: item.rowVersion + 1,
    unit: item.unit,
    stockSteps: item.stockSteps,
    reservedSteps: item.reservedSteps,
    imagePath: item.imagePath,
  );

  ProductCategory _copyCategory(ProductCategory category) => ProductCategory(
    id: category.id,
    name: category.name,
    rowVersion: category.rowVersion + 1,
  );

  @override
  Future<void> archiveItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    final current = _products[item.id];
    if (current == null || current.rowVersion != item.rowVersion) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    _products.remove(item.id);
    _deletedProducts[item.id] = _copyProduct(item);
    _productChanges.add(++_revision);
  }

  @override
  Future<void> archiveItems(
    List<CatalogItem> items, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    for (final item in items) {
      if (_products[item.id]?.rowVersion != item.rowVersion) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
    }
    for (final item in items) {
      await archiveItem(
        item,
        deviceId: deviceId,
        timestampUtcMs: timestampUtcMs,
      );
    }
  }

  @override
  Future<void> archiveMatching(
    CatalogPageQuery query, {
    required int expectedCount,
    required int expectedRevision,
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    final matches = _page(
      CatalogPageQuery(
        scope: query.scope,
        search: query.search,
        categoryId: query.categoryId,
        limit: _products.length,
      ),
    );
    if (matches.total != expectedCount ||
        matches.revision != expectedRevision) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    await archiveItems(
      matches.items,
      deviceId: deviceId,
      timestampUtcMs: timestampUtcMs,
    );
  }

  @override
  Future<void> restoreItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
    bool withoutBarcode = false,
  }) async {
    final current = _deletedProducts[item.id];
    if (current == null || current.rowVersion != item.rowVersion) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    if (item.categoryId != null && !_categories.containsKey(item.categoryId)) {
      throw const CatalogException(CatalogErrorCode.invalidCategory);
    }
    _deletedProducts.remove(item.id);
    _products[item.id] = _copyProduct(item, removeBarcode: withoutBarcode);
    _productChanges.add(++_revision);
  }

  @override
  Future<void> archiveCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
    bool unassignProducts = false,
    int? expectedLinkedProducts,
  }) async {
    final current = _categories[category.id];
    if (current == null || current.rowVersion != category.rowVersion) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    final linked = await countProductsInCategory(category.id);
    if (expectedLinkedProducts != null && expectedLinkedProducts != linked) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    if (linked > 0 && !unassignProducts) {
      throw const CatalogException(CatalogErrorCode.categoryHasProducts);
    }
    _categories.remove(category.id);
    _deletedCategories[category.id] = _copyCategory(category);
    if (linked > 0) {
      for (final product in _products.values.toList()) {
        if (product.categoryId == category.id) {
          _products[product.id] = _copyProduct(
            product,
            replaceCategory: true,
            categoryId: null,
          );
        }
      }
      _productChanges.add(++_revision);
    }
    _categoryChanges.add(1);
  }

  @override
  Future<void> restoreCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    final current = _deletedCategories[category.id];
    if (current == null || current.rowVersion != category.rowVersion) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    _deletedCategories.remove(category.id);
    _categories[category.id] = _copyCategory(category);
    _categoryChanges.add(1);
  }

  @override
  Future<void> insertItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _products[item.id] = item;
    _productChanges.add(++_revision);
  }

  @override
  Future<void> updateItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _products[item.id] = item;
    _productChanges.add(++_revision);
  }

  @override
  Future<void> insertCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _categories[category.id] = category;
    _categoryChanges.add(1);
  }

  @override
  Future<void> updateCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _categories[category.id] = category;
    _categoryChanges.add(1);
  }

  List<CatalogItem> get liveProducts => List.unmodifiable(_products.values);
  List<CatalogItem> get deletedProducts =>
      List.unmodifiable(_deletedProducts.values);
  List<ProductCategory> get liveCategories =>
      List.unmodifiable(_categories.values);

  Future<void> dispose() async {
    await _productChanges.close();
    await _categoryChanges.close();
  }
}

void main() {
  const deviceId = 'b88a5525-974b-478c-a2dd-9b1b3b322777';
  const productId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const categoryId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';

  Widget scopedApp(Widget child, _CatalogFixture repository) {
    final commands = CatalogCommands(
      repository: repository,
      clock: const SystemClock(),
      ids: const UuidV7Generator(),
      currency: Currency('USD', 2),
      deviceId: deviceId,
    );
    return ProviderScope(
      overrides: [
        catalogRepositoryProvider.overrideWith((ref) => repository),
        catalogCommandsProvider.overrideWith((ref) async => commands),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }

  // Bound settling to avoid waiting indefinitely for a continuously
  // scheduled animation or a widget that cannot stabilize.
  Future<void> settle(WidgetTester tester) async {
    // Limit the test to 160 pumps (8 seconds of simulated frame time).
    // WidgetTester.pumpAndSettle does not accept a timeout in this SDK.
    for (var attempt = 0; attempt < 160; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (!tester.binding.hasScheduledFrame) {
        return;
      }
    }
    fail('Archive UI did not settle after 160 pumps (8 simulated seconds).');
  }

  testWidgets('changing pages clears both global and individual selection', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1100, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _CatalogFixture(
      products: [
        for (var i = 0; i < 61; i++)
          CatalogItem(
            id: 'product-$i',
            name: 'Product ${i.toString().padLeft(2, '0')}',
            price: Money(100, Currency('USD', 2)),
            categoryId: null,
            barcode: null,
            isActive: true,
            rowVersion: 1,
            stockSteps: 10,
          ),
      ],
    );
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      scopedApp(const ProductManagementScreen(active: true), repository),
    );
    await settle(tester);
    final master = find.byKey(const Key('select-product-page'));
    final delete = find.byKey(const Key('archive-selected-products'));
    await tester.tap(master);
    await settle(tester);
    await tester.tap(find.byKey(const Key('select-all-matching-products')));
    await settle(tester);
    expect(delete, findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog-page-next')));
    await settle(tester);
    expect(tester.widget<Checkbox>(master).value, false);
    expect(delete, findsNothing);
    await tester.tap(master);
    await settle(tester);
    await tester.tap(find.byKey(const Key('catalog-page-previous')));
    await settle(tester);
    expect(tester.widget<Checkbox>(master).value, false);
    expect(delete, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'delete confirmation hides a product and Deleted can restore it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 840));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _CatalogFixture(
        products: [
          CatalogItem(
            id: productId,
            name: 'Rice',
            price: Money(275, Currency('USD', 2)),
            categoryId: null,
            barcode: null,
            isActive: true,
            rowVersion: 1,
          ),
        ],
      );
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        scopedApp(const ProductManagementScreen(active: true), repository),
      );
      await settle(tester);
      expect(
        find.byKey(const Key('delete-product-$productId')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('delete-product-$productId')));
      await settle(tester);
      expect(find.byKey(const Key('confirm-product-archive')), findsOneWidget);
      expect(repository.liveProducts, hasLength(1));

      await tester.tap(find.byKey(const Key('confirm-product-archive')));
      await settle(tester);
      expect(repository.liveProducts, isEmpty);
      expect(repository.deletedProducts, hasLength(1));

      await tester.tap(find.text('Deleted').first);
      await settle(tester);
      expect(
        find.byKey(const Key('restore-product-$productId')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('restore-product-$productId')));
      await settle(tester);
      expect(repository.liveProducts, hasLength(1));
      expect(repository.deletedProducts, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'category deletion with products requires explicit unassignment',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(920, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _CatalogFixture(
        categories: [const ProductCategory(id: categoryId, name: 'Drinks')],
        products: [
          CatalogItem(
            id: productId,
            name: 'Water',
            price: Money(275, Currency('USD', 2)),
            categoryId: categoryId,
            barcode: null,
            isActive: true,
            rowVersion: 1,
          ),
        ],
      );
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        scopedApp(CategoryManagementScreen(onBack: () {}), repository),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('category-delete-$categoryId')));
      await settle(tester);
      expect(find.byKey(const Key('confirm-category-archive')), findsOneWidget);
      expect(repository.liveProducts.single.categoryId, categoryId);

      await tester.tap(find.byKey(const Key('confirm-category-archive')));
      await settle(tester);
      expect(repository.liveProducts.single.categoryId, isNull);
      expect(repository.liveCategories, isEmpty);

      await tester.tap(find.byKey(const Key('category-deleted-filter')));
      await settle(tester);
      expect(
        find.byKey(const Key('category-restore-$categoryId')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('category-restore-$categoryId')));
      await settle(tester);
      expect(repository.liveCategories, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );
}
