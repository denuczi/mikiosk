import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/stock_quantity.dart';

/// Receipts add a positive quantity; corrections set a physical count.
enum InventoryStockOperation { receipt, adjustment }

enum InventoryStockError {
  invalidQuantity,
  invalidReason,
  unchanged,
  stale,
  reserved,
}

final class InventoryStockException implements Exception {
  const InventoryStockException(this.code);
  final InventoryStockError code;
}

final class InventoryStockChange {
  InventoryStockChange({
    required this.product,
    required this.operation,
    required String quantity,
    required String reason,
  }) : reason = reason.trim(),
       resultingSteps = _result(product, operation, quantity) {
    if (this.reason.isEmpty ||
        this.reason.length > 240 ||
        RegExp(r'[\x00-\x1F\x7F]').hasMatch(this.reason)) {
      throw const InventoryStockException(InventoryStockError.invalidReason);
    }
    if (resultingSteps == product.stockSteps) {
      throw const InventoryStockException(InventoryStockError.unchanged);
    }
  }

  final CatalogItem product;
  final InventoryStockOperation operation;
  final String reason;
  final int resultingSteps;

  static int _result(
    CatalogItem product,
    InventoryStockOperation operation,
    String raw,
  ) {
    final int steps;
    try {
      steps = StockQuantity.parse(raw, product.unit);
    } on FormatException {
      throw const InventoryStockException(InventoryStockError.invalidQuantity);
    } on RangeError {
      throw const InventoryStockException(InventoryStockError.invalidQuantity);
    }
    final result = operation == InventoryStockOperation.receipt
        ? product.stockSteps + steps
        : steps;
    if (!StockQuantity.valid(result, product.unit) ||
        (operation == InventoryStockOperation.receipt && steps == 0)) {
      throw const InventoryStockException(InventoryStockError.invalidQuantity);
    }
    return result;
  }
}

abstract interface class InventoryStockRepository {
  Future<void> apply(
    InventoryStockChange change, {
    required String deviceId,
    required int timestampUtcMs,
  });
}
