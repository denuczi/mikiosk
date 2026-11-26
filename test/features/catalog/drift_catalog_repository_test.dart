import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

void main() {
  late AppDatabase database;
  late DriftCatalogRepository repository;
  final currency = Currency('USD', 2);
  const device = 'b88a5525-974b-478c-a2dd-9b1b3b322777';
  const time = 1795305600000;

  CatalogItem item(
    String id,
    String? barcode, {
    int rowVersion = 1,
    String? imagePath,
  }) {
    return CatalogItem(
      id: id,
      name: 'Test product',
      price: Money(375, currency),
      categoryId: null,
      barcode: barcode,
      isActive: true,
      rowVersion: rowVersion,
      imagePath: imagePath,
    );
  }

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftCatalogRepository(
      database,
      const UuidV7Generator(),
      access: const CommercialAccess.unprotected(),
    );
  });

  tearDown(() async => database.close());

  test(
    'v6 schema retains catalog tables and unique active barcode index',
    () async {
      expect(
        (await database.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        database.schemaVersion,
      );
      final rows = await database
          .customSelect("SELECT name FROM sqlite_master WHERE type='table'")
          .get();
      final names = rows.map((row) => row.read<String>('name')).toSet();
      expect(
        names,
        containsAll([
          'store_profiles',
          'catalog_categories',
          'catalog_products',
          'catalog_barcodes',
        ]),
      );
    },
  );

  test(
    'product without image and barcode survives a local database read',
    () async {
      await repository.insertItem(
        item('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', null),
        deviceId: device,
        timestampUtcMs: time,
      );
      final items = await repository.watchItems().first;
      expect(items.single.name, 'Test product');
      expect(items.single.price.minorUnits, 375);
      expect(items.single.barcode, isNull);
      expect(items.single.imagePath, isNull);
    },
  );

  test('cost history is exact, immutable and paginated', () async {
    const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    CatalogItem productWithCost(
      int? minor,
      int version, {
      String name = 'Rice',
    }) => CatalogItem(
      id: id,
      name: name,
      price: Money(1000, currency),
      cost: minor == null ? null : Money(minor, currency),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: version,
    );
    await repository.insertItem(
      productWithCost(0, 1),
      deviceId: device,
      timestampUtcMs: time,
    );
    await repository.updateItem(
      productWithCost(425, 1),
      deviceId: device,
      timestampUtcMs: time + 1,
    );
    await repository.updateItem(
      productWithCost(425, 2, name: 'Renamed'),
      deviceId: device,
      timestampUtcMs: time + 2,
    );
    await expectLater(
      repository.updateItem(
        productWithCost(-1, 3),
        deviceId: device,
        timestampUtcMs: time + 3,
      ),
      throwsA(isA<CatalogException>()),
    );
    expect((await repository.findSellableById(id))!.cost?.minorUnits, 425);
    await repository.updateItem(
      productWithCost(null, 3),
      deviceId: device,
      timestampUtcMs: time + 4,
    );
    final current = (await repository.findSellableById(id))!;
    expect(current.cost, isNull);
    final first = await repository.costHistory(id, limit: 2);
    expect(first.map((entry) => entry.cost?.minorUnits), [null, 425]);
    final second = await repository.costHistory(
      id,
      beforeId: first.last.id,
      limit: 2,
    );
    expect(second.single.cost?.minorUnits, 0);
    await expectLater(
      database.customStatement('DELETE FROM product_cost_records'),
      throwsA(isA<Exception>()),
    );
    await repository.archiveItem(
      current,
      deviceId: device,
      timestampUtcMs: time + 5,
    );
    expect(await repository.costHistory(id), hasLength(3));
  });

  test(
    'selling price history records price edits independently of costs',
    () async {
      const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      CatalogItem product(int price, int version, {int cost = 100}) =>
          CatalogItem(
            id: id,
            name: 'Milk',
            price: Money(price, currency),
            cost: Money(cost, currency),
            categoryId: null,
            barcode: null,
            isActive: true,
            rowVersion: version,
          );
      await repository.insertItem(
        product(375, 1),
        deviceId: device,
        timestampUtcMs: time,
      );
      await repository.updateItem(
        product(500, 1),
        deviceId: device,
        timestampUtcMs: time + 1,
      );
      await repository.updateItem(
        product(500, 2, cost: 150),
        deviceId: device,
        timestampUtcMs: time + 2,
      );
      final prices = await repository.priceHistory(id, limit: 1);
      expect(prices.single.price.minorUnits, 500);
      expect(prices.single.isBaseline, isFalse);
      final older = await repository.priceHistory(
        id,
        beforeId: prices.single.id,
        limit: 1,
      );
      expect(older.single.price.minorUnits, 375);
      expect(older.single.isBaseline, isTrue);
      expect(await repository.priceHistory(id), hasLength(2));
      expect(
        (await repository.costHistory(id))
            .map((entry) => entry.cost?.minorUnits),
        [150, 100],
      );
      await expectLater(
        database.customStatement('DELETE FROM product_price_records'),
        throwsA(isA<Exception>()),
      );
    },
  );

  test('product image reference persists, updates and clears', () async {
    const productId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    const firstImage = 'product-images/first.png';
    const secondImage = 'product-images/second.webp';
    await repository.insertItem(
      item(productId, '4006381333931', imagePath: firstImage),
      deviceId: device,
      timestampUtcMs: time,
    );
    var current = (await repository.watchItems().first).single;
    expect(current.imagePath, firstImage);
    expect(
      (await repository
              .watchPage(const CatalogPageQuery(scope: CatalogPageScope.active))
              .first)
          .items
          .single
          .imagePath,
      firstImage,
    );

    await repository.updateItem(
      CatalogItem(
        id: current.id,
        name: current.name,
        price: current.price,
        categoryId: current.categoryId,
        barcode: current.barcode,
        isActive: current.isActive,
        rowVersion: current.rowVersion,
        imagePath: secondImage,
      ),
      deviceId: device,
      timestampUtcMs: time + 1,
    );
    current = (await repository.watchItems().first).single;
    expect(current.imagePath, secondImage);

    await repository.updateItem(
      CatalogItem(
        id: current.id,
        name: current.name,
        price: current.price,
        categoryId: current.categoryId,
        barcode: current.barcode,
        isActive: current.isActive,
        rowVersion: current.rowVersion,
        imagePath: null,
      ),
      deviceId: device,
      timestampUtcMs: time + 2,
    );
    expect((await repository.watchItems().first).single.imagePath, isNull);
  });

  test('archived products keep their image reference', () async {
    const productId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    const imagePath = 'product-images/archived.jpg';
    await repository.insertItem(
      item(productId, null, imagePath: imagePath),
      deviceId: device,
      timestampUtcMs: time,
    );
    final current = (await repository.watchItems().first).single;
    expect(current.imagePath, imagePath);
    await repository.archiveItem(
      current,
      deviceId: device,
      timestampUtcMs: time + 1,
    );
    final archived = (await repository.watchArchivedItems().first).single;
    expect(archived.imagePath, imagePath);
  });

  test('duplicate barcode rolls back the second product atomically', () async {
    await repository.insertItem(
      item('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '4006381333931'),
      deviceId: device,
      timestampUtcMs: time,
    );
    await expectLater(
      repository.insertItem(
        item('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', '4006381333931'),
        deviceId: device,
        timestampUtcMs: time,
      ),
      throwsA(isA<CatalogException>()),
    );
    expect((await repository.watchItems().first).length, 1);
  });

  test('stale update does not overwrite a newer product', () async {
    await repository.insertItem(
      item('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '4006381333931'),
      deviceId: device,
      timestampUtcMs: time,
    );
    final current = (await repository.watchItems().first).single;
    await repository.updateItem(
      CatalogItem(
        id: current.id,
        name: 'New name',
        price: current.price,
        categoryId: null,
        barcode: current.barcode,
        isActive: true,
        rowVersion: current.rowVersion,
      ),
      deviceId: device,
      timestampUtcMs: time + 1,
    );
    await expectLater(
      repository.updateItem(
        current,
        deviceId: device,
        timestampUtcMs: time + 2,
      ),
      throwsA(isA<CatalogException>()),
    );
    final changed = (await repository.watchItems().first).single;
    expect(changed.name, 'New name');
    expect(changed.rowVersion, 2);
  });

  test('product/category relation refuses nonexistent categories', () async {
    final wrongCategory = CatalogItem(
      id: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
      name: 'Rice',
      price: Money(300, currency),
      categoryId: 'missing-category',
      barcode: null,
      isActive: true,
      rowVersion: 1,
    );
    await expectLater(
      repository.insertItem(
        wrongCategory,
        deviceId: device,
        timestampUtcMs: time,
      ),
      throwsA(isA<CatalogException>()),
    );
    expect(await repository.watchItems().first, isEmpty);
  });

  test(
    'renaming a category preserves product references and rejects stale edits',
    () async {
      const id = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';
      await repository.insertCategory(
        const ProductCategory(id: id, name: 'Drinks'),
        deviceId: device,
        timestampUtcMs: time,
      );
      await repository.insertItem(
        CatalogItem(
          id: 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
          name: 'Water',
          price: Money(250, currency),
          categoryId: id,
          barcode: null,
          isActive: true,
          rowVersion: 1,
        ),
        deviceId: device,
        timestampUtcMs: time,
      );
      final current = (await repository.watchCategories().first).single;
      await repository.updateCategory(
        ProductCategory(
          id: id,
          name: 'Beverages',
          rowVersion: current.rowVersion,
        ),
        deviceId: device,
        timestampUtcMs: time + 1,
      );
      final categories = await repository.watchCategories().first;
      expect(categories.single.name, 'Beverages');
      expect(categories.single.rowVersion, 2);
      expect((await repository.watchItems().first).single.categoryId, id);
      await expectLater(
        repository.updateCategory(
          current,
          deviceId: device,
          timestampUtcMs: time + 2,
        ),
        throwsA(isA<CatalogException>()),
      );
      await repository.insertCategory(
        const ProductCategory(
          id: 'ffffffff-ffff-4fff-8fff-ffffffffffff',
          name: 'Snacks',
        ),
        deviceId: device,
        timestampUtcMs: time,
      );
      await expectLater(
        repository.updateCategory(
          ProductCategory(id: id, name: 'snacks', rowVersion: 2),
          deviceId: device,
          timestampUtcMs: time + 3,
        ),
        throwsA(isA<CatalogException>()),
      );
      expect(
        (await repository.watchCategories().first).first.name,
        'Beverages',
      );
    },
  );
}
