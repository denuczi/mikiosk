import '../../../core/domain/money.dart';
import '../../catalog/domain/catalog_models.dart';
import 'price_calculation.dart';

/// A local, non-persistent draft. This does not represent a completed sale.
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

  int get unitCount => lines.values.fold(0, (sum, line) => sum + line.quantity);

  Money get subtotal => priceBreakdown.subtotal;

  Money get total => priceBreakdown.total;

  DraftPriceBreakdown get priceBreakdown {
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

  DraftCart add(CatalogItem item) {
    if (!item.isActive) throw StateError('Inactive products cannot be added');
    if (item.price.currency != currency) {
      throw ArgumentError('Product currency does not match draft currency');
    }
    final existing = lines[item.id];
    if (existing != null) {
      return withQuantity(item.id, existing.quantity + 1);
    }
    return _checked({
      ...lines,
      item.id: DraftCartLine(
        productId: item.id,
        name: item.name,
        categoryId: item.categoryId,
        unitPrice: item.price,
        quantity: 1,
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
    if (quantity < 0 || quantity > 99999) {
      throw RangeError.range(quantity, 0, 99999, 'quantity');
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
    DiscountRate? discount,
  }) : discount = discount ?? DiscountRate.zero {
    if (quantity <= 0 || quantity > 99999) {
      throw RangeError.range(quantity, 1, 99999, 'quantity');
    }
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
  final int quantity;
  final DiscountRate discount;

  Money get gross => unitPrice.times(quantity);

  Money get discountAmount => PricingMath.percentage(gross, discount);

  Money get net => gross - discountAmount;

  DraftCartLine copyWith({required int quantity, DiscountRate? discount}) =>
      DraftCartLine(
        productId: productId,
        name: name,
        categoryId: categoryId,
        unitPrice: unitPrice,
        quantity: quantity,
        discount: discount ?? this.discount,
      );
}
