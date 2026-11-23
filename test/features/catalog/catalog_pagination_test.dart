import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/data/app_database.dart';
import 'package:kiosk_pos/core/data/uuid_v7_generator.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/data/drift_catalog_repository.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';

void main() {
  const device = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const created = 1795305600000;
  late AppDatabase db;
  late DriftCatalogRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftCatalogRepository(db, const UuidV7Generator());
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
}
