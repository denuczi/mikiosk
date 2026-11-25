import '../../../core/domain/quantity.dart';

enum InventoryMovementKind {
  baseline,
  opening,
  adjustment,
  sale,
  receipt,
  saleReturn,
}

/// A snapshot of physical stock. Baselines observe stock at migration time;
/// they must not be interpreted as purchases or historical stock additions.
final class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.previousSteps,
    required this.resultingSteps,
    required this.kind,
    required this.recordedAtUtcMs,
    required this.deviceId,
    required this.saleId,
    this.reason,
  });

  final int id;
  final String productId;
  final String productName;
  final QuantityUnit unit;
  final int previousSteps;
  final int resultingSteps;
  final InventoryMovementKind kind;
  final int recordedAtUtcMs;
  final String deviceId;
  final String? saleId;
  final String? reason;

  int get deltaSteps => resultingSteps - previousSteps;
}

abstract interface class InventoryHistoryRepository {
  /// Bounded, newest-recorded-first history. [beforeId] is exclusive;
  /// the append sequence is stable even if the device clock moves backwards.
  Future<List<InventoryMovement>> history({
    String? productId,
    String search = '',
    InventoryMovementKind? kind,
    int? fromUtcMs,
    int? untilUtcMs,
    int? beforeId,
    int limit = 50,
  });
}
