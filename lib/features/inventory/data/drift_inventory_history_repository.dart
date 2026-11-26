import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/quantity.dart';
import '../domain/inventory_history.dart';

final class DriftInventoryHistoryRepository
    implements InventoryHistoryRepository {
  const DriftInventoryHistoryRepository(
    this._database, {
    required this._access,
  });
  final CommercialAccess _access;

  final AppDatabase _database;

  @override
  Future<List<InventoryMovement>> history({
    String? productId,
    String search = '',
    InventoryMovementKind? kind,
    int? fromUtcMs,
    int? untilUtcMs,
    int? beforeId,
    int limit = 50,
  }) async {
    _access.require(AccessAction.manageCatalog);
    if (limit < 1 || limit > 100 || (beforeId != null && beforeId < 1)) {
      throw RangeError('Invalid inventory history page');
    }
    if (fromUtcMs != null && untilUtcMs != null && fromUtcMs >= untilUtcMs) {
      throw ArgumentError('Invalid inventory history date range');
    }
    final clauses = <String>['1 = 1'];
    final variables = <Variable<Object>>[];
    if (productId != null) {
      clauses.add('m.product_id = ?');
      variables.add(Variable.withString(productId));
    }
    if (kind != null) {
      clauses.add('m.kind = ?');
      variables.add(
        Variable.withString(
          kind == InventoryMovementKind.receipt ||
                  kind == InventoryMovementKind.saleReturn
              ? 'adjustment'
              : kind.name,
        ),
      );
      if (kind == InventoryMovementKind.receipt) {
        clauses.add("d.operation = 'receipt'");
      } else if (kind == InventoryMovementKind.saleReturn) {
        clauses.add("rl.return_id IS NOT NULL");
      } else if (kind == InventoryMovementKind.adjustment) {
        clauses.add(
          "(d.operation IS NULL OR d.operation = 'adjustment') AND rl.return_id IS NULL",
        );
      }
    }
    if (fromUtcMs != null) {
      clauses.add('m.recorded_at >= ?');
      variables.add(Variable.withInt(fromUtcMs));
    }
    if (untilUtcMs != null) {
      clauses.add('m.recorded_at < ?');
      variables.add(Variable.withInt(untilUtcMs));
    }
    if (beforeId != null) {
      clauses.add('m.id < ?');
      variables.add(Variable.withInt(beforeId));
    }
    final term = search.trim();
    if (term.isNotEmpty) {
      final escaped = term
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      clauses.add(r"product_name LIKE ? ESCAPE '\' COLLATE NOCASE");
      variables.add(Variable.withString('%$escaped%'));
    }
    final rows = await _database
        .customSelect(
          'SELECT m.id, m.product_id, m.product_name, m.unit_code, '
          'm.previous_steps, m.resulting_steps, m.recorded_at, m.device_id, COALESCE(m.sale_id,r.sale_id) AS sale_id, d.reason, '
          "CASE WHEN rl.return_id IS NOT NULL THEN 'saleReturn' WHEN d.operation = 'receipt' THEN 'receipt' ELSE m.kind END AS effective_kind "
          'FROM inventory_movements m LEFT JOIN inventory_adjustment_details d '
          'ON d.movement_id = m.id LEFT JOIN sale_return_stock_links rl ON rl.movement_id=m.id LEFT JOIN sale_returns r ON r.id=rl.return_id WHERE ${clauses.join(' AND ')} '
          'ORDER BY m.id DESC LIMIT ?',
          variables: [...variables, Variable.withInt(limit)],
        )
        .get();
    return List.unmodifiable([
      for (final row in rows)
        InventoryMovement(
          id: row.read<int>('id'),
          productId: row.read<String>('product_id'),
          productName: row.read<String>('product_name'),
          unit: QuantityUnit.fromCode(row.read<String>('unit_code')),
          previousSteps: row.read<int>('previous_steps'),
          resultingSteps: row.read<int>('resulting_steps'),
          kind: InventoryMovementKind.values.byName(
            row.read<String>('effective_kind'),
          ),
          recordedAtUtcMs: row.read<int>('recorded_at'),
          deviceId: row.read<String>('device_id'),
          saleId: row.readNullable<String>('sale_id'),
          reason: row.readNullable<String>('reason'),
        ),
    ]);
  }
}
