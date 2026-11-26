import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../catalog/domain/catalog_models.dart';
import 'price_calculation.dart';

/// An immutable, non-fiscal draft. Persistence is handled by DraftRepository.
/// Names and prices are snapshotted on first addition, including after edits
/// to the catalog. Discounts do not modify catalog prices or saved stock.
final class DraftCart {
  DraftCart({
    required this.currency,
    Map<String, DraftCartLine> lines = const {},
    DiscountRate? orderDiscount,
  }) : lines = Map.unmodifiable(lines),
       orderDiscount = orderDiscount ?? DiscountRate.zero;

  final Currency currency;
  final Map<String, DraftCartLine> lines;
  final DiscountRate orderDiscount;

  bool get isEmpty => lines.isEmpty;

  bool get hasManualDiscounts =>
      orderDiscount.basisPoints != 0 ||
      lines.values.any((line) => line.discount.basisPoints != 0);

  /// An inherited draft can be sold by a cashier after removing manual
  /// discounts. Product prices, quantities and coupons are not changed.
  DraftCart withoutManualDiscounts() => _checked({
    for (final entry in lines.entries)
      entry.key: entry.value.discount.basisPoints == 0
          ? entry.value
          : entry.value.copyWith(
              quantity: entry.value.quantity,
              discount: DiscountRate.zero,
            ),
  }, discount: DiscountRate.zero);

  /// Badge count: whole pieces plus one entry for each measured product.
  int get unitCount => lines.values.fold(
    0,
    (sum, line) => sum + (line.unit == QuantityUnit.each ? line.quantity : 1),
  );

  int get lineCount => lines.length;

  Money get subtotal => priceBreakdown.subtotal;

  Money get total => priceBreakdown.total;

  // Immutable snapshots can reuse their exact totals across validation, UI and
  // serialization instead of recalculating every line for each consumer.
  late final DraftPriceBreakdown priceBreakdown = _calculatePriceBreakdown();

  DraftPriceBreakdown _calculatePriceBreakdown() {
    var subtotal = Money(0, currency);
    var lineDiscount = Money(0, currency);
    for (final line in lines.values) {
      subtotal = subtotal + line.gross;
      lineDiscount = lineDiscount + line.discountAmount;
    }
    final afterLineDiscount = subtotal - lineDiscount;
    final discount = PricingMath.percentage(afterLineDiscount, orderDiscount);
    return DraftPriceBreakdown(
      subtotal: subtotal,
      lineDiscount: lineDiscount,
      orderDiscount: discount,
      total: afterLineDiscount - discount,
    );
  }

  DraftCart add(CatalogItem item, {int? steps}) {
    final increment = steps ?? item.unit.scale;
    if (increment <= 0 || increment > 99999 * item.unit.scale) {
      throw RangeError.range(increment, 1, 99999 * item.unit.scale, 'steps');
    }
    if (!item.isActive) throw StateError('Inactive products cannot be added');
    if (item.price.currency != currency) {
      throw ArgumentError('Product currency does not match draft currency');
    }
    final existing = lines[item.id];
    if (existing != null) {
      if (existing.unit != item.unit) {
        throw StateError('Product unit changed; remove and re-add the line');
      }
      return withQuantity(item.id, existing.quantity + increment);
    }
    return _checked({
      ...lines,
      item.id: DraftCartLine(
        productId: item.id,
        name: item.name,
        categoryId: item.categoryId,
        unitPrice: item.price,
        quantity: increment,
        unit: item.unit,
      ),
    });
  }

  DraftCart withQuantity(String productId, int quantity) {
    final existing = lines[productId];
    if (existing == null) return this;
    return withLineOptions(
      productId,
      quantity: quantity,
      discount: existing.discount,
    );
  }

  /// Applies both edits atomically; an invalid quantity or overflow cannot
  /// leave a partially modified draft visible in the widget tree.
  DraftCart withLineOptions(
    String productId, {
    required int quantity,
    required DiscountRate discount,
  }) {
    final existing = lines[productId];
    if (existing == null) throw StateError('Product is not in this draft');
    if (quantity < 0 || quantity > 99999 * existing.unit.scale) {
      throw RangeError.range(
        quantity,
        0,
        99999 * existing.unit.scale,
        'quantity',
      );
    }
    final updated = Map<String, DraftCartLine>.of(lines);
    if (quantity == 0) {
      updated.remove(productId);
    } else {
      updated[productId] = existing.copyWith(
        quantity: quantity,
        discount: discount,
      );
    }
    return _checked(updated);
  }

  /// Explicit repricing never happens in response to catalog edits alone.
  /// Changing the pricing unit requires removing and re-adding the product.
  DraftCart repriceLine(CatalogItem current) {
    final existing = lines[current.id];
    if (existing == null ||
        !current.isActive ||
        current.unit != existing.unit ||
        current.price.currency != currency) {
      throw StateError('Cannot reprice missing or incompatible product');
    }
    return _checked({
      ...lines,
      current.id: existing.copyWith(
        quantity: existing.quantity,
        unitPrice: current.price,
      ),
    });
  }

  DraftCart withOrderDiscount(DiscountRate discount) =>
      _checked(lines, discount: discount);

  DraftCart _checked(
    Map<String, DraftCartLine> updated, {
    DiscountRate? discount,
  }) {
    final next = DraftCart(
      currency: currency,
      lines: updated,
      orderDiscount: discount ?? orderDiscount,
    );
    next.priceBreakdown; // Fail before an invalid draft becomes visible.
    return next;
  }

  DraftCart clear() => DraftCart(currency: currency);
}

final class DraftCartLine {
  DraftCartLine({
    required this.productId,
    required this.name,
    this.categoryId,
    required this.unitPrice,
    required this.quantity,
    this.unit = QuantityUnit.each,
    DiscountRate? discount,
  }) : discount = discount ?? DiscountRate.zero {
    ExactQuantity(quantity, unit);
    if (unitPrice.minorUnits < 0) {
      throw ArgumentError.value(
        unitPrice,
        'unitPrice',
        'Price must be nonnegative',
      );
    }
  }

  final String productId;
  final String name;
  final String? categoryId;
  final Money unitPrice;

  /// Number of exact unit increments, not floating-point quantities.
  final int quantity;
  final QuantityUnit unit;
  final DiscountRate discount;

  ExactQuantity get exactQuantity => ExactQuantity(quantity, unit);

  late final Money gross = PricingMath.extendedPrice(unitPrice, exactQuantity);

  late final Money discountAmount = PricingMath.percentage(gross, discount);

  Money get net => gross - discountAmount;

  DraftCartLine copyWith({
    required int quantity,
    DiscountRate? discount,
    Money? unitPrice,
  }) => DraftCartLine(
    productId: productId,
    name: name,
    categoryId: categoryId,
    unitPrice: unitPrice ?? this.unitPrice,
    quantity: quantity,
    unit: unit,
    discount: discount ?? this.discount,
  );
}
