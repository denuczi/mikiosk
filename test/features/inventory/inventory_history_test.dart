import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/features/inventory/data/drift_inventory_history_repository.dart';
import 'package:mikiosk/features/inventory/domain/inventory_history.dart';

void main() {
  late AppDatabase db;
  late DriftInventoryHistoryRepository repository;
  const productId = '69f819be-b15b-4717-b4b3-a09af110feba';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftInventoryHistoryRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    await db
        .into(db.catalogProducts)
        .insert(
          CatalogProductsCompanion.insert(
            id: productId,
            name: 'Rice 100%',
            priceMinor: 100,
            currencyCode: 'USD',
            currencyFractionDigits: 2,
            deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
            createdAt: 1000,
            updatedAt: 1000,
            rowVersion: 1,
            stockSteps: const Value(10),
          ),
        );
  });

  tearDown(() => db.close());

  Future<void> setStock(int steps, int timestamp) => db.customStatement(
    'UPDATE catalog_products SET stock_steps = ?, updated_at = ?, '
    'row_version = row_version + 1 WHERE id = ?',
    [steps, timestamp, productId],
  );

  test('records adjustments and ignores nonphysical changes', () async {
    await setStock(15, 2000);
    await setStock(12, 3000);
    await setStock(12, 4000);
    await db.customStatement('UPDATE catalog_products SET reserved_steps = 2');
    await db.customStatement("UPDATE catalog_products SET name = 'Renamed'");
    final entries = await repository.history(productId: productId);
    expect(entries.map((entry) => entry.deltaSteps), [-3, 5, 10]);
    expect(entries.first.previousSteps, 15);
    expect(entries.first.resultingSteps, 12);
    expect(entries.first.productName, 'Rice 100%');
    expect(entries.last.kind, InventoryMovementKind.opening);
    expect(entries.first.kind, InventoryMovementKind.adjustment);
    final page = await repository.history(limit: 1);
    final next = await repository.history(beforeId: page.single.id, limit: 1);
    expect(next.single.id, entries[1].id);
    expect(await repository.history(search: '%'), hasLength(3));
    expect(await repository.history(search: '_'), isEmpty);
    expect(
      await repository.history(
        kind: InventoryMovementKind.adjustment,
        fromUtcMs: 2000,
        untilUtcMs: 3000,
      ),
      hasLength(1),
    );
  });

  test('rolls back ledger entries and protects immutable records', () async {
    await expectLater(
      db.transaction(() async {
        await setStock(20, 2000);
        throw StateError('Rollback');
      }),
      throwsStateError,
    );
    expect((await db.select(db.catalogProducts).getSingle()).stockSteps, 10);
    expect(await repository.history(), hasLength(1));
    await expectLater(
      db.customStatement('UPDATE inventory_movements SET resulting_steps = 9'),
      throwsA(anything),
    );
    await expectLater(
      db.customStatement('DELETE FROM inventory_movements'),
      throwsA(anything),
    );
    await expectLater(setStock(-1, 3000), throwsA(anything));
    expect(await repository.history(), hasLength(1));
    await expectLater(repository.history(limit: 101), throwsRangeError);
    await expectLater(
      repository.history(fromUtcMs: 3000, untilUtcMs: 2000),
      throwsArgumentError,
    );
  });
}
