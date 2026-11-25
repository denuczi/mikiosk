import '../../../core/domain/money.dart';
import '../../regional/domain/country_pack.dart';

/// Units of destination currency per one major unit of source currency.
/// Decimal arithmetic is exact; rounding occurs once, half up, at the target scale.
final class CurrencyConversionRate {
  CurrencyConversionRate(String raw, {this.nominal = false})
    : decimal = raw.trim().replaceAll(',', '.') {
    if (!RegExp(r'^\d{1,12}(?:\.\d{1,12})?$').hasMatch(decimal)) {
      throw const FormatException('Invalid conversion rate');
    }
    final parts = decimal.split('.');
    final fraction = parts.length == 2 ? parts.last : '';
    _numerator = BigInt.parse(parts.first + fraction);
    _denominator = BigInt.from(10).pow(fraction.length);
    if (_numerator <= BigInt.zero || (nominal && _numerator != _denominator)) {
      throw const FormatException(
        'Invalid conversion rate for selected method',
      );
    }
  }

  final String decimal;
  final bool nominal;
  late final BigInt _numerator;
  late final BigInt _denominator;

  Money convert(Money source, Currency target) {
    if (source.minorUnits < 0) {
      throw const FormatException('Negative amount');
    }
    final numerator =
        BigInt.from(source.minorUnits) *
        _numerator *
        BigInt.from(10).pow(target.fractionDigits);
    final denominator =
        _denominator * BigInt.from(10).pow(source.currency.fractionDigits);
    final result =
        (numerator * BigInt.from(2) + denominator) ~/
        (denominator * BigInt.from(2));
    if (result > (BigInt.one << 63) - BigInt.one) {
      throw const FormatException('Converted amount exceeds storage bounds');
    }
    return Money(result.toInt(), target);
  }
}

enum CurrencyChangeFailure {
  openCashSession,
  pendingCheckout,
  drafts,
  debt,
  stale,
  invalidAmounts,
  zeroPrice,
  zeroCost,
  zeroMinimum,
  zeroDiscount,
}

final class CurrencyChangeException implements Exception {
  const CurrencyChangeException(
    this.reason, {
    this.recordName,
    this.affectedCount = 1,
    this.sampleNames = const [],
  });
  final String? recordName;
  final int affectedCount;
  final List<String> sampleNames;
  final CurrencyChangeFailure reason;
}

typedef CurrencyChangeSample = ({
  String name,
  Money before,
  Money after,
  Money? costBefore,
  Money? costAfter,
});

final class CurrencyChangePreview {
  const CurrencyChangePreview({
    required this.source,
    required this.target,
    required this.rate,
    required this.products,
    required this.promotions,
    required this.customers,
    required this.samples,
    required this.zeroAmounts,
    required this.revision,
  });
  final Currency source;
  final CountryPack target;
  final CurrencyConversionRate rate;
  final int products;
  final int promotions;
  final int customers;
  final List<CurrencyChangeSample> samples;
  final int zeroAmounts;
  final String revision;
}

abstract interface class StoreCurrencyChangeRepository {
  Future<CurrencyChangePreview> preview(
    CountryPack target,
    CurrencyConversionRate rate,
  );
  Future<void> apply(CurrencyChangePreview expected);
}
