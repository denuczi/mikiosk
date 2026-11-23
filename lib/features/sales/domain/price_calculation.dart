import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';

/// Percentage represented in hundredths of one percent (100.00% = 10000).
/// Values are validated before use; no floating-point input is accepted.
final class DiscountRate {
  DiscountRate(this.basisPoints) {
    if (basisPoints < 0 || basisPoints > 10000) {
      throw RangeError.range(basisPoints, 0, 10000, 'basisPoints');
    }
  }

  factory DiscountRate.parse(String input) {
    final text = input.trim();
    final match = RegExp(r'^(\d{1,3})(?:[.,](\d{1,2}))?$').firstMatch(text);
    if (match == null) {
      throw FormatException(
        'Expected a percentage with up to two decimal digits',
        input,
      );
    }
    final whole = int.parse(match.group(1)!);
    final decimalPart = match.group(2);
    final fraction = decimalPart == null
        ? 0
        : int.parse(decimalPart.padRight(2, '0'));
    return DiscountRate(whole * 100 + fraction);
  }

  static final DiscountRate zero = DiscountRate(0);

  final int basisPoints;

  String toDecimalString() {
    final whole = basisPoints ~/ 100;
    final fraction = basisPoints % 100;
    if (fraction == 0) return '$whole';
    if (fraction % 10 == 0) return '$whole.${fraction ~/ 10}';
    return '$whole.${fraction.toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) =>
      other is DiscountRate && other.basisPoints == basisPoints;

  @override
  int get hashCode => basisPoints.hashCode;
}

/// Tax calculation strategy for a *validated* future regional pack.
/// Generic non-fiscal packs do not enable taxes in the draft cart.
enum TaxTreatment { included, added }

final class TaxQuote {
  const TaxQuote({required this.net, required this.tax, required this.total});

  final Money net;
  final Money tax;
  final Money total;
}

/// Exact, integer-only arithmetic shared by discounts and tax calculations.
/// Tax rounding is explicitly per taxable amount; per-invoice allocation is
/// a separate country-pack decision and must not be inferred here.
abstract final class PricingMath {
  static final BigInt _min = -(BigInt.one << 63);
  static final BigInt _max = (BigInt.one << 63) - BigInt.one;

  static int _bounded(BigInt value) {
    if (value < _min || value > _max) {
      throw RangeError('Monetary result exceeds signed 64-bit storage');
    }
    return value.toInt();
  }

  static BigInt _roundUnsigned(
    BigInt numerator,
    BigInt denominator,
    RoundingMode mode,
  ) {
    if (denominator <= BigInt.zero || numerator < BigInt.zero) {
      throw ArgumentError(
        'Expected nonnegative numerator and positive denominator',
      );
    }
    final whole = numerator ~/ denominator;
    final remainder = numerator.remainder(denominator);
    final doubleRemainder = remainder * BigInt.from(2);
    final increment =
        doubleRemainder > denominator ||
        (doubleRemainder == denominator &&
            (mode == RoundingMode.halfUp || whole.isOdd));
    return whole + (increment ? BigInt.one : BigInt.zero);
  }

  /// Price is per full kilogram/liter or piece. Round half-up only after
  /// multiplying the unit price by the exact scaled quantity.
  static Money extendedPrice(Money unitPrice, ExactQuantity quantity) {
    if (unitPrice.minorUnits < 0) {
      throw ArgumentError.value(unitPrice, 'unitPrice');
    }
    final total = _roundUnsigned(
      BigInt.from(unitPrice.minorUnits) * BigInt.from(quantity.steps),
      BigInt.from(quantity.unit.scale),
      RoundingMode.halfUp,
    );
    return Money(_bounded(total), unitPrice.currency);
  }

  static Money percentage(
    Money amount,
    DiscountRate rate, {
    RoundingMode rounding = RoundingMode.halfUp,
  }) {
    if (amount.minorUnits < 0) {
      throw ArgumentError.value(amount, 'amount', 'Amount must be nonnegative');
    }
    final result = _roundUnsigned(
      BigInt.from(amount.minorUnits) * BigInt.from(rate.basisPoints),
      BigInt.from(10000),
      rounding,
    );
    return Money(_bounded(result), amount.currency);
  }

  static TaxQuote tax(
    Money taxableAmount, {
    required int rateBasisPoints,
    required TaxTreatment treatment,
    RoundingMode rounding = RoundingMode.halfUp,
  }) {
    if (taxableAmount.minorUnits < 0) {
      throw ArgumentError.value(
        taxableAmount,
        'taxableAmount',
        'Amount must be nonnegative',
      );
    }
    // A generous ceiling prevents malformed pack data from overflowing
    // denominators or creating nonsensical multi-thousand-percent taxes.
    if (rateBasisPoints < 0 || rateBasisPoints > 100000) {
      throw RangeError.range(rateBasisPoints, 0, 100000, 'rateBasisPoints');
    }
    final denominator = treatment == TaxTreatment.included
        ? BigInt.from(10000 + rateBasisPoints)
        : BigInt.from(10000);
    final taxMinor = _bounded(
      _roundUnsigned(
        BigInt.from(taxableAmount.minorUnits) * BigInt.from(rateBasisPoints),
        denominator,
        rounding,
      ),
    );
    final tax = Money(taxMinor, taxableAmount.currency);
    if (treatment == TaxTreatment.included) {
      return TaxQuote(net: taxableAmount - tax, tax: tax, total: taxableAmount);
    }
    return TaxQuote(net: taxableAmount, tax: tax, total: taxableAmount + tax);
  }
}

/// Breakdown of a non-fiscal draft. The order discount applies after line
/// discounts, so the same amount is never discounted twice accidentally.
final class DraftPriceBreakdown {
  const DraftPriceBreakdown({
    required this.subtotal,
    required this.lineDiscount,
    required this.orderDiscount,
    required this.total,
  });

  final Money subtotal;
  final Money lineDiscount;
  final Money orderDiscount;
  final Money total;

  Money get totalDiscount => lineDiscount + orderDiscount;
}
