import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

void main() {
  const deviceId = 'b88a5525-974b-478c-a2dd-9b1b3b322777';
  const timestamp = 1795305600000;
  const barcode = '4006381333931';
  const productId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const secondId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  const categoryId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
  const secondaryCategoryId = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';

  late AppDatabase db;
  late DriftCatalogRepository repository;

  CatalogItem product(
    String id, {
    String? category,
    String? code,
    bool active = true,
  }) => CatalogItem(
    id: id,
    name: 'Product $id',
    price: Money(750, Currency('USD', 2)),
    categoryId: category,
    barcode: code,
    isActive: active,
    rowVersion: 1,
  );

  Future<void> addProduct(CatalogItem item) => repository.insertItem(
    item,
    deviceId: deviceId,
    timestampUtcMs: timestamp,
  );

  Future<void> addCategory(String id, String name) => repository.insertCategory(
    ProductCategory(id: id, name: name),
    deviceId: deviceId,
    timestampUtcMs: timestamp,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftCatalogRepository(
      db,
      const UuidV7Generator(),
      access: const CommercialAccess.unprotected(),
    );
  });
  tearDown(() async => db.close());

  test(
    'archiving a product is versioned and removes it from POS queries',
    () async {
      await addProduct(product(productId, code: barcode));
      final active = (await repository.watchItems().first).single;
      await repository.archiveItem(
        active,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 100,
      );
      expect(await repository.watchItems().first, isEmpty);
      final archived = (await repository.watchArchivedItems().first).single;
      expect(archived.id, productId);
      expect(archived.barcode, barcode);
      expect(archived.rowVersion, 2);
      final row = await db
          .customSelect(
            'SELECT deleted_at, row_version, price_minor FROM catalog_products WHERE id = ?',
            variables: [Variable.withString(productId)],
          )
          .getSingle();
      expect(row.read<int>('deleted_at'), timestamp + 100);
      expect(row.read<int>('row_version'), 2);
      expect(row.read<int>('price_minor'), 750);
      await expectLater(
        repository.archiveItem(
          active,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 200,
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.code,
            'code',
            CatalogErrorCode.staleRecord,
          ),
        ),
      );
      expect(
        (await repository.watchArchivedItems().first).single.rowVersion,
        2,
      );
    },
  );

  test(
    'restoration reactivates the previous barcode without old edited codes',
    () async {
      await addProduct(product(productId, code: barcode));
      final before = (await repository.watchItems().first).single;
      await repository.archiveItem(
        before,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      await repository.restoreItem(
        (await repository.watchArchivedItems().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 2,
      );
      final restored = (await repository.watchItems().first).single;
      expect(restored.barcode, barcode);
      expect(restored.rowVersion, 3);
      expect(await repository.watchArchivedItems().first, isEmpty);
    },
  );

  test(
    'timestamp collisions do not reactivate edited-out historical barcodes',
    () async {
      await addProduct(product(productId, code: 'CODE-OLD'));
      final before = (await repository.watchItems().first).single;
      await repository.updateItem(
        CatalogItem(
          id: before.id,
          name: before.name,
          price: before.price,
          categoryId: before.categoryId,
          barcode: 'CODE-NEW',
          isActive: before.isActive,
          rowVersion: before.rowVersion,
        ),
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      await repository.archiveItem(
        (await repository.watchItems().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      final archived = (await repository.watchArchivedItems().first).single;
      expect(archived.barcode, 'CODE-NEW');
      await repository.restoreItem(
        archived,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 3,
      );
      expect((await repository.watchItems().first).single.barcode, 'CODE-NEW');
      final codes = await db
          .customSelect(
            'SELECT value FROM catalog_barcodes WHERE product_id = ? '
            'AND deleted_at IS NULL',
            variables: [Variable.withString(productId)],
          )
          .get();
      expect(codes.map((row) => row.read<String>('value')).toList(), [
        'CODE-NEW',
      ]);
    },
  );

  test(
    'a reused barcode cannot be stolen; recovery without it is explicit',
    () async {
      await addProduct(product(productId, code: barcode));
      await repository.archiveItem(
        (await repository.watchItems().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      await addProduct(product(secondId, code: barcode));
      final archived = (await repository.watchArchivedItems().first).single;
      await expectLater(
        repository.restoreItem(
          archived,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 2,
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.code,
            'code',
            CatalogErrorCode.duplicateBarcode,
          ),
        ),
      );
      expect(await repository.watchItems().first, hasLength(1));
      await repository.restoreItem(
        archived,
        withoutBarcode: true,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 3,
      );
      final items = await repository.watchItems().first;
      expect(items, hasLength(2));
      expect(
        items.singleWhere((item) => item.id == productId).barcode,
        equals(null),
      );
      expect(items.singleWhere((item) => item.id == secondId).barcode, barcode);
    },
  );

  test(
    'barcode archival failure rolls back the entire product deletion',
    () async {
      await addProduct(product(productId, code: barcode));
      await db.customStatement(
        'CREATE TRIGGER prevent_archive BEFORE UPDATE OF deleted_at '
        'ON catalog_barcodes WHEN NEW.deleted_at IS NOT NULL BEGIN '
        "SELECT RAISE(ABORT, 'blocked'); END",
      );
      await expectLater(
        repository.archiveItem(
          (await repository.watchItems().first).single,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 1,
        ),
        throwsA(isA<Exception>()),
      );
      expect(await repository.watchItems().first, hasLength(1));
      expect(await repository.watchArchivedItems().first, isEmpty);
    },
  );

  test('bulk unassignment failure rolls back the category deletion', () async {
    await addCategory(categoryId, 'Drinks');
    await addProduct(product(productId, category: categoryId));
    await db.customStatement(
      'CREATE TRIGGER prevent_unassign BEFORE UPDATE OF category_id '
      'ON catalog_products WHEN NEW.category_id IS NULL BEGIN '
      "SELECT RAISE(ABORT, 'blocked'); END",
    );
    await expectLater(
      repository.archiveCategory(
        (await repository.watchCategories().first).single,
        unassignProducts: true,
        expectedLinkedProducts: 1,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      ),
      throwsA(isA<Exception>()),
    );
    expect(await repository.watchCategories().first, hasLength(1));
    expect((await repository.watchItems().first).single.categoryId, categoryId);
  });

  test(
    'category counts are aggregated by SQLite and exclude archived rows',
    () async {
      await addCategory(categoryId, 'Drinks');
      await addProduct(product(productId, category: categoryId));
      await addProduct(product(secondId, category: categoryId, active: false));
      expect(
        (await repository.watchCategoryProductCounts().first)[categoryId],
        2,
      );
      await repository.archiveItem(
        (await repository.watchItems().first).firstWhere(
          (item) => item.id == productId,
        ),
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      expect(
        (await repository.watchCategoryProductCounts().first)[categoryId],
        1,
      );
    },
  );

  test(
    'category with live products cannot be archived without explicit choice',
    () async {
      await addCategory(categoryId, 'Drinks');
      await addProduct(product(productId, category: categoryId));
      final category = (await repository.watchCategories().first).single;
      expect(await repository.countProductsInCategory(categoryId), 1);
      await expectLater(
        repository.archiveCategory(
          category,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 1,
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.code,
            'code',
            CatalogErrorCode.categoryHasProducts,
          ),
        ),
      );
      expect(await repository.watchCategories().first, hasLength(1));
      expect(
        (await repository.watchItems().first).single.categoryId,
        categoryId,
      );
    },
  );

  test(
    'explicit unassignment is atomic and advances affected product versions',
    () async {
      await addCategory(categoryId, 'Drinks');
      await addProduct(product(productId, category: categoryId));
      await addProduct(product(secondId, category: categoryId, active: false));
      final category = (await repository.watchCategories().first).single;
      await repository.archiveCategory(
        category,
        unassignProducts: true,
        expectedLinkedProducts: 2,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      expect(await repository.watchCategories().first, isEmpty);
      expect(await repository.watchArchivedCategories().first, hasLength(1));
      final items = await repository.watchItems().first;
      expect(items, hasLength(2));
      expect(
        items.every((item) => item.categoryId == null && item.rowVersion == 2),
        isTrue,
      );
      await repository.restoreCategory(
        (await repository.watchArchivedCategories().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 2,
      );
      expect(await repository.watchCategories().first, hasLength(1));
      expect((await repository.watchCategories().first).single.rowVersion, 3);
      // Restoring the category does not silently reassign products.
      expect(
        (await repository.watchItems().first).every(
          (item) => item.categoryId == null,
        ),
        isTrue,
      );
    },
  );

  test(
    'a category count that changed after confirmation rejects the operation',
    () async {
      await addCategory(categoryId, 'Drinks');
      await addProduct(product(productId, category: categoryId));
      final selected = (await repository.watchCategories().first).single;
      await addProduct(product(secondId, category: categoryId));
      await expectLater(
        repository.archiveCategory(
          selected,
          unassignProducts: true,
          expectedLinkedProducts: 1,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 1,
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.code,
            'code',
            CatalogErrorCode.staleRecord,
          ),
        ),
      );
      expect(await repository.watchCategories().first, hasLength(1));
      expect(
        (await repository.watchItems().first).every(
          (item) => item.categoryId == categoryId,
        ),
        isTrue,
      );
    },
  );

  test(
    'restoring a category rejects an existing category name collision',
    () async {
      await addCategory(categoryId, 'Drinks');
      await repository.archiveCategory(
        (await repository.watchCategories().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      await addCategory(secondaryCategoryId, 'DRINKS');
      await expectLater(
        repository.restoreCategory(
          (await repository.watchArchivedCategories().first).single,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 2,
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.code,
            'code',
            CatalogErrorCode.invalidCategory,
          ),
        ),
      );
      expect(await repository.watchCategories().first, hasLength(1));
      expect(await repository.watchArchivedCategories().first, hasLength(1));
    },
  );

  test(
    'archived product retains category link and requires category restoration',
    () async {
      await addCategory(categoryId, 'Drinks');
      await addProduct(product(productId, category: categoryId));
      await repository.archiveItem(
        (await repository.watchItems().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 1,
      );
      await repository.archiveCategory(
        (await repository.watchCategories().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 2,
      );
      final archivedProduct =
          (await repository.watchArchivedItems().first).single;
      await expectLater(
        repository.restoreItem(
          archivedProduct,
          deviceId: deviceId,
          timestampUtcMs: timestamp + 3,
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.code,
            'code',
            CatalogErrorCode.invalidCategory,
          ),
        ),
      );
      expect(await repository.watchItems().first, isEmpty);
      await repository.restoreCategory(
        (await repository.watchArchivedCategories().first).single,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 4,
      );
      await repository.restoreItem(
        archivedProduct,
        deviceId: deviceId,
        timestampUtcMs: timestamp + 5,
      );
      expect(
        (await repository.watchItems().first).single.categoryId,
        categoryId,
      );
    },
  );
}
