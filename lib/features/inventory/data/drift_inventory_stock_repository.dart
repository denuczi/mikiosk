import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../domain/inventory_stock.dart';

final class DriftInventoryStockRepository implements InventoryStockRepository {
  const DriftInventoryStockRepository(this._database, {required this._access});
  final CommercialAccess _access;
  final AppDatabase _database;

  @override
  Future<void> apply(
    InventoryStockChange change, {
    required String deviceId,
    required int timestampUtcMs,
  }) => _database.transaction(() async {
    _access.require(AccessAction.manageCatalog);
    final product = change.product;
    final table = _database.catalogProducts;
    final current = await (_database.select(
      table,
    )..where((row) => row.id.equals(product.id))).getSingleOrNull();
    if (current == null ||
        current.deletedAt != null ||
        current.rowVersion != product.rowVersion ||
        current.unitCode != product.unit.code ||
        current.stockSteps != product.stockSteps) {
      throw const InventoryStockException(InventoryStockError.stale);
    }
    if (change.resultingSteps < current.reservedSteps) {
      throw const InventoryStockException(InventoryStockError.reserved);
    }
    final revision = current.rowVersion + 1;
    final updated =
        await (_database.update(table)..where(
              (row) =>
                  row.id.equals(product.id) &
                  row.rowVersion.equals(current.rowVersion) &
                  row.deletedAt.isNull() &
                  row.stockSteps.equals(current.stockSteps) &
                  row.reservedSteps.equals(current.reservedSteps),
            ))
            .write(
              CatalogProductsCompanion(
                stockSteps: Value(change.resultingSteps),
                rowVersion: Value(revision),
                updatedAt: Value(timestampUtcMs),
                deviceId: Value(deviceId),
              ),
            );
    if (updated != 1) {
      throw const InventoryStockException(InventoryStockError.stale);
    }
    // The existing stock trigger records the movement. Attach its reason in
    // this transaction, so neither the stock nor the reason can commit alone.
    final movement = await _database
        .customSelect(
          "SELECT id FROM inventory_movements WHERE product_id = ? AND kind = 'adjustment' "
          'AND product_version = ? AND previous_steps = ? AND resulting_steps = ? ORDER BY id DESC LIMIT 1',
          variables: [
            Variable.withString(product.id),
            Variable.withInt(revision),
            Variable.withInt(current.stockSteps),
            Variable.withInt(change.resultingSteps),
          ],
        )
        .getSingle();
    await _database.customStatement(
      'INSERT INTO inventory_adjustment_details (movement_id, operation, reason) VALUES (?, ?, ?)',
      [movement.read<int>('id'), change.operation.name, change.reason],
    );
  });
}
