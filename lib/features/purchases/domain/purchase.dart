import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../catalog/domain/catalog_models.dart';

final class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.contact,
    required this.reference,
    required this.revision,
    this.archived = false,
  });
  final String id;
  final String name;
  final String contact;
  final String reference;
  final int revision;
  final bool archived;
}

final class PurchaseLine {
  PurchaseLine({
    required this.product,
    required this.quantity,
    required this.cost,
  }) {
    if (quantity.unit != product.unit ||
        cost.currency != product.price.currency ||
        cost.minorUnits < 0) {
      throw const FormatException('Invalid purchase line');
    }
  }
  final CatalogItem product;
  final ExactQuantity quantity;
  final Money cost;

  Money get total {
    final numerator =
        BigInt.from(cost.minorUnits) * BigInt.from(quantity.steps);
    final scale = BigInt.from(quantity.unit.scale);
    final rounded = (numerator + scale ~/ BigInt.from(2)) ~/ scale;
    if (rounded > (BigInt.one << 63) - BigInt.one) {
      throw RangeError('Purchase total exceeds storage range');
    }
    return Money(rounded.toInt(), cost.currency);
  }
}

final class PurchaseDraft {
  PurchaseDraft({
    required this.id,
    required this.supplier,
    required this.reference,
    required this.currency,
    required List<PurchaseLine> lines,
    required this.updateCost,
  }) : lines = List.unmodifiable(lines) {
    if (lines.isEmpty ||
        lines.length > maxLines ||
        reference.length > 120 ||
        lines.map((line) => line.product.id).toSet().length != lines.length ||
        lines.any((line) => line.cost.currency != currency)) {
      throw const FormatException('Invalid purchase');
    }
  }
  static const maxLines = 100;
  final String id;
  final Supplier supplier;
  final String reference;
  final Currency currency;
  final List<PurchaseLine> lines;
  final bool updateCost;
  Money get total =>
      lines.fold(Money(0, currency), (sum, line) => sum + line.total);
}

final class PurchaseRecord {
  const PurchaseRecord(
    this.id,
    this.supplier,
    this.reference,
    this.total,
    this.recordedAt,
  );
  final String id;
  final String supplier;
  final String reference;
  final Money total;
  final int recordedAt;
}

final class ReceivedLine {
  const ReceivedLine(this.name, this.quantity, this.cost, this.total);
  final String name;
  final ExactQuantity quantity;
  final Money cost;
  final Money total;
}

abstract interface class PurchaseRepository {
  Future<List<Supplier>> suppliers({
    required String search,
    required int offset,
    required bool archived,
  });
  Future<void> saveSupplier(Supplier supplier);
  Future<void> setArchived(Supplier supplier, bool archived);
  Future<List<PurchaseRecord>> history({required int offset});
  Future<List<ReceivedLine>> details(String id);
  Future<void> receive(PurchaseDraft draft);
}
