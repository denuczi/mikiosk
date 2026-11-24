import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/core/domain/id_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_commands.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/catalog/domain/catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/product_cost_history.dart';

final class _FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 22);
}

final class _SequenceIds implements IdGenerator {
  int current = 0;

  @override
  String next() => 'id-${++current}';
}

final class _RecordingCatalog implements CatalogRepository {
  final items = <CatalogItem>[];
  final categories = <ProductCategory>[];

  @override
  Stream<CatalogPage> watchPage(CatalogPageQuery query) => Stream.value(
    CatalogPage(
      items: List<CatalogItem>.unmodifiable(items.take(query.limit)),
      total: items.length,
    ),
  );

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
    for (final item in items) {
      if (item.isActive && item.barcode == barcode) return item;
    }
    return null;
  }

  @override
  Stream<List<CatalogItem>> watchItems() => Stream.value(items);

  @override
  Stream<List<ProductCategory>> watchCategories() => Stream.value(categories);

  @override
  Stream<List<CatalogItem>> watchArchivedItems() => Stream.value(const []);

  @override
  Stream<List<ProductCategory>> watchArchivedCategories() =>
      Stream.value(const []);

  @override
  Future<int> countProductsInCategory(String id) async =>
      items.where((item) => item.categoryId == id).length;

  @override
  Stream<Map<String, int>> watchCategoryProductCounts() => Stream.value({
    for (final category in categories)
      category.id: items.where((item) => item.categoryId == category.id).length,
  });

  @override
  Future<void> archiveItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    items.removeWhere((current) => current.id == item.id);
  }

  @override
  Future<void> archiveItems(
    List<CatalogItem> items, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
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
    throw UnsupportedError('Bulk query not used in command fixture');
  }

  @override
  Future<void> restoreItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
    bool withoutBarcode = false,
  }) async {
    items.add(item);
  }

  @override
  Future<void> archiveCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
    bool unassignProducts = false,
    int? expectedLinkedProducts,
  }) async {
    categories.removeWhere((current) => current.id == category.id);
  }

  @override
  Future<void> restoreCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    categories.add(category);
  }

  @override
  Future<void> insertItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    items.add(item);
  }

  @override
  Future<void> updateItem(
    CatalogItem item, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    items.removeWhere((current) => current.id == item.id);
    items.add(item);
  }

  @override
  Future<void> updateCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    final index = categories.indexWhere((value) => value.id == category.id);
    if (index < 0 || categories[index].rowVersion != category.rowVersion) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    categories[index] = ProductCategory(
      id: category.id,
      name: category.name,
      rowVersion: category.rowVersion + 1,
    );
  }

  @override
  Future<void> insertCategory(
    ProductCategory category, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    categories.add(category);
  }
}

void main() {
  late _RecordingCatalog repository;
  late CatalogCommands commands;

  setUp(() {
    repository = _RecordingCatalog();
    commands = CatalogCommands(
      repository: repository,
      clock: _FixedClock(),
      ids: _SequenceIds(),
      currency: Currency('USD', 2),
      deviceId: 'device-1',
    );
  });

  test('creates a product with only name and price', () async {
    await commands.create(const ProductInput(name: '  Rice  ', price: '16,25'));
    expect(repository.items.single.name, 'Rice');
    expect(repository.items.single.price.minorUnits, 1625);
    expect(repository.items.single.barcode, isNull);
    expect(repository.items.single.categoryId, isNull);
  });

  test(
    'optional cost distinguishes missing, zero, and invalid values',
    () async {
      await commands.create(const ProductInput(name: 'Rice', price: '10'));
      expect(repository.items.single.cost, isNull);
      await commands.update(
        repository.items.single,
        const ProductInput(name: 'Rice', price: '10', cost: '0'),
      );
      expect(repository.items.single.cost?.minorUnits, 0);
      await commands.update(
        repository.items.single,
        const ProductInput(name: 'Rice', price: '12'),
      );
      expect(repository.items.single.cost?.minorUnits, 0);
      await commands.update(
        repository.items.single,
        const ProductInput(name: 'Rice', price: '12', cost: '3,25'),
      );
      expect(repository.items.single.cost?.minorUnits, 325);
      for (final invalid in ['-1', 'NaN', '1.234,56', '1.999']) {
        await expectLater(
          commands.update(
            repository.items.single,
            ProductInput(name: 'Rice', price: '12', cost: invalid),
          ),
          throwsA(
            isA<CatalogException>().having(
              (e) => e.code,
              'code',
              CatalogErrorCode.invalidCost,
            ),
          ),
        );
      }
      expect(repository.items.single.cost?.minorUnits, 325);
      await commands.update(
        repository.items.single,
        const ProductInput(name: 'Rice', price: '12', cost: ''),
      );
      expect(repository.items.single.cost, isNull);
    },
  );

  test('rejects negative or ambiguous prices without writing data', () async {
    for (final bad in ['-1', '1.234,50', 'NaN', '', '1.999']) {
      await expectLater(
        commands.create(ProductInput(name: 'Rice', price: bad)),
        throwsA(isA<CatalogException>()),
      );
    }
    expect(repository.items, isEmpty);
  });

  test('validates EAN-13 check digits and permits Code 128', () async {
    await commands.create(
      const ProductInput(
        name: 'Coffee',
        price: '5.50',
        barcode: '4006381333931',
      ),
    );
    await commands.create(
      const ProductInput(
        name: 'Coffee pack',
        price: '12',
        barcode: 'PK-COFFEE-12',
      ),
    );
    await expectLater(
      commands.create(
        const ProductInput(
          name: 'Invalid',
          price: '12',
          barcode: '4006381333932',
        ),
      ),
      throwsA(isA<CatalogException>()),
    );
    expect(repository.items.length, 2);
  });

  test('editing keeps the identifier and optimistic row version', () async {
    await commands.create(const ProductInput(name: 'Rice', price: '3.00'));
    final existing = repository.items.single;
    await commands.update(
      existing,
      const ProductInput(name: 'Rice', price: '3.75'),
    );
    expect(repository.items.single.id, existing.id);
    expect(repository.items.single.rowVersion, existing.rowVersion);
    expect(repository.items.single.price.minorUnits, 375);
  });

  test('renaming a category keeps its identity and validates names', () async {
    await commands.addCategory('  Drinks  ');
    final original = repository.categories.single;
    await commands.renameCategory(original, 'Beverages');
    final updated = repository.categories.single;
    expect(updated.id, original.id);
    expect(updated.name, 'Beverages');
    expect(updated.rowVersion, original.rowVersion + 1);
    await expectLater(
      commands.renameCategory(original, 'Stale rename'),
      throwsA(isA<CatalogException>()),
    );
    await expectLater(
      commands.renameCategory(updated, ''),
      throwsA(isA<CatalogException>()),
    );
  });
}
