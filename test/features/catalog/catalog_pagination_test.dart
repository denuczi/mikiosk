import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

void main() {
  const device = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const created = 1795305600000;
  late AppDatabase db;
  late DriftCatalogRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftCatalogRepository(
      db,
      const UuidV7Generator(),
      access: const CommercialAccess.unprotected(),
    );
  });
  tearDown(() async => db.close());

  test('100+ products are returned in stable, bounded pages', () async {
    for (var index = 0; index < 105; index++) {
      await repository.insertItem(
        CatalogItem(
          id: '${index.toString().padLeft(8, '0')}-1111-4111-8111-111111111111',
          name: 'Product ${index.toString().padLeft(3, '0')}',
          price: Money(100 + index, Currency('USD', 2)),
          categoryId: null,
          barcode: null,
          isActive: true,
          rowVersion: 1,
        ),
        deviceId: device,
        timestampUtcMs: created,
      );
    }
    final first = await repository
        .watchPage(
          const CatalogPageQuery(scope: CatalogPageScope.sellable, limit: 60),
        )
        .first;
    final second = await repository
        .watchPage(
          const CatalogPageQuery(
            scope: CatalogPageScope.sellable,
            limit: 60,
            offset: 60,
          ),
        )
        .first;
    expect(first.total, 105);
    expect(first.items, hasLength(60));
    expect(second.total, 105);
    expect(second.items, hasLength(45));
    expect(first.items.first.name, 'Product 000');
    expect(second.items.first.name, 'Product 060');
    expect({
      ...first.items.map((item) => item.id),
      ...second.items.map((item) => item.id),
    }, hasLength(105));
  });

  test(
    'search treats LIKE metacharacters as literal and uses barcode index',
    () async {
      await repository.insertItem(
        CatalogItem(
          id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
          name: 'Price 100%_special',
          price: Money(100, Currency('USD', 2)),
          categoryId: null,
          barcode: '1234567890123',
          isActive: true,
          rowVersion: 1,
        ),
        deviceId: device,
        timestampUtcMs: created,
      );
      await repository.insertItem(
        CatalogItem(
          id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          name: 'Price 100 apples',
          price: Money(100, Currency('USD', 2)),
          categoryId: null,
          barcode: null,
          isActive: true,
          rowVersion: 1,
        ),
        deviceId: device,
        timestampUtcMs: created,
      );
      final matched = await repository
          .watchPage(
            const CatalogPageQuery(
              scope: CatalogPageScope.sellable,
              search: '%_',
            ),
          )
          .first;
      expect(matched.total, 1);
      expect(matched.items.single.id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
      final barcode = await repository.findSellableByBarcode('1234567890123');
      expect(barcode?.id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
      expect(await repository.findSellableByBarcode('0000000000000'), isNull);
    },
  );

  test(
    'category, active flag and archive all filter at database level',
    () async {
      const categoryId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
      await repository.insertCategory(
        const ProductCategory(id: categoryId, name: 'Drinks'),
        deviceId: device,
        timestampUtcMs: created,
      );
      await repository.insertItem(
        CatalogItem(
          id: 'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
          name: 'Water',
          price: Money(100, Currency('USD', 2)),
          categoryId: categoryId,
          barcode: 'LIVE-01',
          isActive: true,
          rowVersion: 1,
        ),
        deviceId: device,
        timestampUtcMs: created,
      );
      await repository.insertItem(
        CatalogItem(
          id: 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
          name: 'Soda',
          price: Money(200, Currency('USD', 2)),
          categoryId: categoryId,
          barcode: null,
          isActive: false,
          rowVersion: 1,
        ),
        deviceId: device,
        timestampUtcMs: created,
      );
      final active = await repository
          .watchPage(
            const CatalogPageQuery(
              scope: CatalogPageScope.sellable,
              categoryId: categoryId,
            ),
          )
          .first;
      expect(active.total, 1);
      expect(active.items.single.id, 'dddddddd-dddd-4ddd-8ddd-dddddddddddd');
      final inactive = await repository
          .watchPage(const CatalogPageQuery(scope: CatalogPageScope.inactive))
          .first;
      expect(inactive.total, 1);
      final live = active.items.single;
      await repository.archiveItem(
        live,
        deviceId: device,
        timestampUtcMs: created + 3,
      );
      expect(await repository.findSellableByBarcode('LIVE-01'), isNull);
      final archived = await repository
          .watchPage(const CatalogPageQuery(scope: CatalogPageScope.archived))
          .first;
      expect(archived.total, 1);
      expect(archived.items.single.barcode, 'LIVE-01');
    },
  );

  test(
    'batch page has the same filtered order without counting again',
    () async {
      for (var i = 0; i < 5; i++) {
        await repository.insertItem(
          CatalogItem(
            id: '${i.toString().padLeft(8, '0')}-1111-4111-8111-111111111111',
            name: i.isEven ? 'Mixed name $i' : 'Other $i',
            price: Money(100, Currency('USD', 2)),
            categoryId: null,
            barcode: 'Code-$i',
            isActive: true,
            rowVersion: 1,
          ),
          deviceId: device,
          timestampUtcMs: created,
        );
      }
      final live = await repository.readPage(
        const CatalogPageQuery(scope: CatalogPageScope.live, search: 'cOdE'),
      );
      expect(live.total, 5);
      await repository.archiveItem(
        live.items.first,
        deviceId: device,
        timestampUtcMs: created + 3,
      );
      for (final scope in [CatalogPageScope.live, CatalogPageScope.archived]) {
        await db.transaction(() async {
          for (final offset in [0, 2, 10]) {
            final query = CatalogPageQuery(
              scope: scope,
              search: 'cOdE',
              offset: offset,
              limit: 2,
            );
            final counted = await repository.readPage(query);
            final items = await repository.readPageItems(query);
            expect(
              items.map((item) => item.id),
              counted.items.map((item) => item.id),
            );
            expect(counted.total, scope == CatalogPageScope.live ? 4 : 1);
          }
        });
      }
    },
  );

  test('invalid page limits are rejected', () {
    expect(
      () => repository.watchPage(
        const CatalogPageQuery(scope: CatalogPageScope.live, limit: 101),
      ),
      throwsRangeError,
    );
    expect(
      () => repository.watchPage(
        const CatalogPageQuery(scope: CatalogPageScope.live, offset: -1),
      ),
      throwsRangeError,
    );
  });
  test('bulk archive is bounded, revision checked and restorable', () async {
    for (var i = 0; i < 125; i++) {
      await repository.insertItem(
        CatalogItem(
          id: '${i.toString().padLeft(8, '0')}-1111-4111-8111-111111111111',
          name: 'Bulk $i',
          price: Money(100, Currency('USD', 2)),
          categoryId: null,
          barcode: 'BULK-$i',
          isActive: true,
          rowVersion: 1,
          stockSteps: 10,
        ),
        deviceId: device,
        timestampUtcMs: created,
      );
    }
    const query = CatalogPageQuery(
      scope: CatalogPageScope.live,
      search: 'Bulk',
    );
    final original = await repository.watchPage(query).first;
    expect(original.total, 125);
    expect(original.items, hasLength(60));
    // Any catalog change invalidates the global selection even if the count stays unchanged.
    await repository.archiveItem(
      original.items.first,
      deviceId: device,
      timestampUtcMs: created,
    );
    final archived =
        (await repository
                .watchPage(
                  const CatalogPageQuery(scope: CatalogPageScope.archived),
                )
                .first)
            .items
            .single;
    await repository.restoreItem(
      archived,
      deviceId: device,
      timestampUtcMs: created + 1,
    );
    await expectLater(
      repository.archiveMatching(
        query,
        expectedCount: original.total,
        expectedRevision: original.revision,
        deviceId: device,
        timestampUtcMs: created + 2,
      ),
      throwsA(isA<CatalogException>()),
    );
    final fresh = await repository.watchPage(query).first;
    expect(fresh.total, 125);
    await repository.archiveMatching(
      query,
      expectedCount: fresh.total,
      expectedRevision: fresh.revision,
      deviceId: device,
      timestampUtcMs: created + 2,
    );
    expect((await repository.watchPage(query).first).total, 0);
    final deleted = await repository
        .watchPage(const CatalogPageQuery(scope: CatalogPageScope.archived))
        .first;
    expect(deleted.total, 125);
    expect(deleted.items.first.stockSteps, 10);
    final restored = deleted.items.first;
    await repository.restoreItem(
      restored,
      deviceId: device,
      timestampUtcMs: created + 3,
    );
    expect(
      (await repository.findSellableByBarcode(restored.barcode!))!.stockSteps,
      10,
    );
  });

  test(
    'explicit selection rolls back when any selected product is stale',
    () async {
      for (var i = 0; i < 2; i++) {
        await repository.insertItem(
          CatalogItem(
            id: '${i.toString().padLeft(8, '0')}-1111-4111-8111-111111111111',
            name: 'Item $i',
            price: Money(100, Currency('USD', 2)),
            categoryId: null,
            barcode: null,
            isActive: true,
            rowVersion: 1,
          ),
          deviceId: device,
          timestampUtcMs: created,
        );
      }
      const query = CatalogPageQuery(scope: CatalogPageScope.live);
      final initial = await repository.watchPage(query).first;
      final second = initial.items.last;
      await repository.updateItem(
        CatalogItem(
          id: second.id,
          name: 'Edited',
          price: second.price,
          categoryId: null,
          barcode: null,
          isActive: true,
          rowVersion: second.rowVersion,
        ),
        deviceId: device,
        timestampUtcMs: created + 1,
      );
      await expectLater(
        repository.archiveItems(
          initial.items,
          deviceId: device,
          timestampUtcMs: created + 2,
        ),
        throwsA(isA<CatalogException>()),
      );
      expect((await repository.watchPage(query).first).total, 2);
    },
  );
}
