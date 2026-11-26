import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/purchases/data/drift_purchase_repository.dart';
import 'package:mikiosk/features/purchases/domain/purchase.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

void main() {
  const ids = UuidV7Generator();
  final currency = Currency('USD', 2);
  late AppDatabase db;
  late DriftPurchaseRepository repository;
  late StoreConfiguration store;
  late Supplier supplier;

  Future<void> setup(AppDatabase database) async {
    store = StoreConfiguration(
      id: ids.next(),
      businessName: 'Store',
      countryPackId: 'generic',
      countryPackVersion: 1,
      currencyCode: 'USD',
      locale: 'en',
      deviceId: ids.next(),
      createdAtUtcMs: 1000,
      updatedAtUtcMs: 1000,
      rowVersion: 1,
    );
    await DriftStoreConfigurationRepository(
      database,
      access: const CommercialAccess.unprotected(),
    ).create(store);
  }

  Future<CatalogItem> product({
    int stock = 1,
    QuantityUnit unit = QuantityUnit.each,
  }) async {
    final id = ids.next();
    await db
        .into(db.catalogProducts)
        .insert(
          CatalogProductsCompanion.insert(
            id: id,
            name: 'Product',
            priceMinor: 500,
            currencyCode: 'USD',
            currencyFractionDigits: 2,
            costMinor: const Value(100),
            unitCode: Value(unit.code),
            stockSteps: Value(stock),
            deviceId: store.deviceId,
            createdAt: 1000,
            updatedAt: 1000,
            rowVersion: 1,
          ),
        );
    return CatalogItem(
      id: id,
      name: 'Product',
      price: Money(500, currency),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
      unit: unit,
      stockSteps: stock,
    );
  }

  PurchaseLine line(CatalogItem item, {int steps = 2, int cost = 150}) =>
      PurchaseLine(
        product: item,
        quantity: ExactQuantity(steps, item.unit),
        cost: Money(cost, currency),
      );
  PurchaseDraft draft(List<PurchaseLine> lines, {bool update = true}) =>
      PurchaseDraft(
        id: ids.next(),
        supplier: supplier,
        reference: 'Invoice',
        currency: currency,
        lines: lines,
        updateCost: update,
      );
  Future<CatalogProduct> current(CatalogItem item) => (db.select(
    db.catalogProducts,
  )..where((r) => r.id.equals(item.id))).getSingle();

  group('Purchase repository', () {
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await setup(db);
      repository = DriftPurchaseRepository(
        db,
        store,
        const SystemClock(),
        access: const CommercialAccess.unprotected(),
      );
      await repository.saveSupplier(
        Supplier(
          id: ids.next(),
          name: 'Supplier',
          contact: '',
          reference: '',
          revision: 0,
        ),
      );
      supplier = (await repository.suppliers(
        search: '',
        offset: 0,
        archived: false,
      )).single;
    });
    tearDown(() async => db.close());

    test('receipt updates stock and optional cost, preserves price and records movement once', () async {
      final item = await product();
      final receipt = draft([line(item)]);
      await repository.receive(receipt);
      final saved = await current(item);
      expect(saved.stockSteps, 3);
      expect(saved.costMinor, 150);
      expect(saved.priceMinor, 500);
      final records = await repository.history(offset: 0);
      expect(records.single.total.minorUnits, 300);
      expect((await repository.details(receipt.id)).single.quantity.steps, 2);
      expect(
        await db
            .customSelect('SELECT * FROM inventory_adjustment_details')
            .get(),
        hasLength(1),
      );
      await expectLater(repository.receive(receipt), throwsA(anything));
      expect((await current(item)).stockSteps, 3);
      expect(await repository.history(offset: 0), hasLength(1));
    });

    test(
      'second invalid line rolls back first product, history and cost',
      () async {
        final first = await product();
        final full = await product(stock: 99999);
        await expectLater(
          repository.receive(draft([line(first), line(full)])),
          throwsRangeError,
        );
        expect((await current(first)).stockSteps, 1);
        expect((await current(first)).costMinor, 100);
        expect(await repository.history(offset: 0), isEmpty);
        expect(
          await db
              .customSelect('SELECT * FROM inventory_adjustment_details')
              .get(),
          isEmpty,
        );
      },
    );

    test(
      'fractional amounts round exactly and cost update can be disabled',
      () async {
        final item = await product(unit: QuantityUnit.kilogram, stock: 1000);
        final receipt = draft([
          line(item, steps: 1250, cost: 101),
        ], update: false);
        expect(receipt.total.minorUnits, 126);
        await repository.receive(receipt);
        expect((await current(item)).stockSteps, 2250);
        expect((await current(item)).costMinor, 100);
      },
    );

    test(
      'archived supplier cannot receive and historical name remains unchanged',
      () async {
        final item = await product();
        await repository.receive(draft([line(item)]));
        await repository.setArchived(supplier, true);
        await expectLater(
          repository.receive(draft([line(item)])),
          throwsStateError,
        );
        expect(
          await repository.suppliers(search: '', offset: 0, archived: false),
          isEmpty,
        );
        expect(
          (await repository.history(offset: 0)).single.supplier,
          'Supplier',
        );
      },
    );

    test('stale product version and duplicate products are rejected', () async {
      final item = await product();
      expect(() => draft([line(item), line(item)]), throwsFormatException);
      await db.customStatement(
        'UPDATE catalog_products SET row_version=2 WHERE id=?',
        [item.id],
      );
      await expectLater(
        repository.receive(draft([line(item)])),
        throwsStateError,
      );
      expect(await repository.history(offset: 0), isEmpty);
    });
  });

  test(
    'v23 upgrade creates procurement schema without touching ledger',
    () async {
      final directory = Directory.systemTemp.createTempSync(
        'mikiosk-purchase-migration-',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/mikiosk.sqlite');
      final initial = AppDatabase(NativeDatabase(file));
      try {
        await initial.customSelect('SELECT 1').get();
      } finally {
        await initial.close();
      }
      final raw = sqlite3.open(file.path);
      try {
        removeV24Purchases(raw);
        raw.execute('PRAGMA user_version=23');
      } finally {
        raw.close();
      }
      final migrated = AppDatabase(NativeDatabase(file));
      try {
        expect(
          await migrated
              .customSelect('SELECT * FROM procurement_receipts')
              .get(),
          isEmpty,
        );
        expect(
          (await migrated.customSelect('PRAGMA user_version').getSingle())
              .read<int>('user_version'),
          migrated.schemaVersion,
        );
        expect(
          await migrated.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      } finally {
        await migrated.close();
      }
    },
  );
}
