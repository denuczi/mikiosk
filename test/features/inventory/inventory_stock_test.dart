import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/inventory/data/drift_inventory_history_repository.dart';
import 'package:mikiosk/features/inventory/data/drift_inventory_stock_repository.dart';
import 'package:mikiosk/features/inventory/domain/inventory_history.dart';
import 'package:mikiosk/features/inventory/domain/inventory_stock.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

void main() {
  const id = '69f819be-b15b-4717-b4b3-a09af110feba';
  const device = 'e6835951-c39a-4159-b593-c2e17ac6f8df';

  CatalogItem item({int stock = 10000, int version = 1}) => CatalogItem(
    id: id,
    name: 'Rice',
    price: Money(100, Currency('USD', 2)),
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: version,
    unit: QuantityUnit.kilogram,
    stockSteps: stock,
  );

  Future<void> seed(AppDatabase db) => db
      .into(db.catalogProducts)
      .insert(
        CatalogProductsCompanion.insert(
          id: id,
          name: 'Rice',
          priceMinor: 100,
          currencyCode: 'USD',
          currencyFractionDigits: 2,
          deviceId: device,
          createdAt: 1000,
          updatedAt: 1000,
          rowVersion: 1,
          unitCode: const Value('kilogram'),
          stockSteps: const Value(10000),
        ),
      )
      .then((_) {});

  InventoryStockChange change(
    InventoryStockOperation operation,
    String quantity, {
    String reason = 'Delivery',
    CatalogItem? product,
  }) => InventoryStockChange(
    product: product ?? item(),
    operation: operation,
    quantity: quantity,
    reason: reason,
  );

  Matcher error(InventoryStockError code) =>
      isA<InventoryStockException>().having((e) => e.code, 'code', code);

  test(
    'validates reason, exact quantity, zero receipts and no-op adjustments',
    () {
      expect(
        () => change(InventoryStockOperation.receipt, '0'),
        throwsA(error(InventoryStockError.invalidQuantity)),
      );
      expect(
        () => change(InventoryStockOperation.receipt, '0.0001'),
        throwsA(error(InventoryStockError.invalidQuantity)),
      );
      expect(
        () => change(InventoryStockOperation.receipt, '99999'),
        throwsA(error(InventoryStockError.invalidQuantity)),
      );
      expect(
        () => change(InventoryStockOperation.adjustment, '10'),
        throwsA(error(InventoryStockError.unchanged)),
      );
      expect(
        () => change(InventoryStockOperation.receipt, '1', reason: '  '),
        throwsA(error(InventoryStockError.invalidReason)),
      );
      expect(
        change(InventoryStockOperation.receipt, '0,125').resultingSteps,
        10125,
      );
      expect(change(InventoryStockOperation.adjustment, '0').resultingSteps, 0);
    },
  );

  test(
    'receipt and correction attach exactly one immutable reason atomically',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await seed(db);
      final repo = DriftInventoryStockRepository(
        db,
        access: const CommercialAccess.unprotected(),
      );
      final history = DriftInventoryHistoryRepository(
        db,
        access: const CommercialAccess.unprotected(),
      );
      final receipt = change(InventoryStockOperation.receipt, '0.125');
      await repo.apply(receipt, deviceId: device, timestampUtcMs: 2000);
      await expectLater(
        repo.apply(receipt, deviceId: device, timestampUtcMs: 2001),
        throwsA(error(InventoryStockError.stale)),
      );
      await repo.apply(
        change(
          InventoryStockOperation.adjustment,
          '9.5',
          reason: 'Physical count',
          product: item(stock: 10125, version: 2),
        ),
        deviceId: device,
        timestampUtcMs: 3000,
      );
      final rows = await history.history();
      expect(rows.map((e) => e.kind), [
        InventoryMovementKind.adjustment,
        InventoryMovementKind.receipt,
        InventoryMovementKind.opening,
      ]);
      expect(rows.map((e) => e.reason), ['Physical count', 'Delivery', null]);
      expect(rows.first.deltaSteps, -625);
      expect(
        (await history.history(kind: InventoryMovementKind.receipt))
            .single
            .deltaSteps,
        125,
      );
      expect(
        (await history.history(kind: InventoryMovementKind.adjustment))
            .single
            .reason,
        'Physical count',
      );
      await expectLater(
        db.customStatement(
          "UPDATE inventory_adjustment_details SET reason = 'Changed'",
        ),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement('DELETE FROM inventory_adjustment_details'),
        throwsA(anything),
      );
    },
  );

  test(
    'reserved stock and metadata write failure do not change balances',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await seed(db);
      final repo = DriftInventoryStockRepository(
        db,
        access: const CommercialAccess.unprotected(),
      );
      await db.customStatement(
        'UPDATE catalog_products SET reserved_steps = 9000',
      );
      await expectLater(
        repo.apply(
          change(InventoryStockOperation.adjustment, '8'),
          deviceId: device,
          timestampUtcMs: 2000,
        ),
        throwsA(error(InventoryStockError.reserved)),
      );
      await db.customStatement(
        "CREATE TRIGGER reject_details BEFORE INSERT ON inventory_adjustment_details BEGIN SELECT RAISE(ABORT, 'test failure'); END",
      );
      await expectLater(
        repo.apply(
          change(InventoryStockOperation.receipt, '1'),
          deviceId: device,
          timestampUtcMs: 2000,
        ),
        throwsA(anything),
      );
      final current = await db.select(db.catalogProducts).getSingle();
      expect(current.stockSteps, 10000);
      expect(current.reservedSteps, 9000);
      expect(current.rowVersion, 1);
      expect(
        await DriftInventoryHistoryRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).history(),
        hasLength(1),
      );
    },
  );

  test('v14 upgrade preserves movements without inventing reasons', () async {
    final dir = await Directory.systemTemp.createTemp('mikiosk_inventory_v14_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/inventory.sqlite');
    final initial = AppDatabase(NativeDatabase(file));
    try {
      await seed(initial);
      await initial.customStatement(
        'UPDATE catalog_products SET stock_steps = 11000, row_version = 2',
      );
    } finally {
      await initial.close();
    }
    final legacy = sqlite3.open(file.path);
    try {
      removeV17Currency(legacy);
      legacy.execute('DROP TABLE store_profile_details');
      legacy.execute('DROP TABLE inventory_adjustment_details');
      legacy.execute('PRAGMA user_version = 14');
    } finally {
      legacy.close();
    }
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final history = DriftInventoryHistoryRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    final rows = await history.history();
    expect(rows.map((e) => e.deltaSteps), [1000, 10000]);
    expect(rows.every((e) => e.reason == null), isTrue);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );
    await DriftInventoryStockRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).apply(
      change(
        InventoryStockOperation.receipt,
        '1',
        product: item(stock: 11000, version: 2),
      ),
      deviceId: device,
      timestampUtcMs: 3000,
    );
    expect((await history.history()).first.kind, InventoryMovementKind.receipt);
  });
}
