/// ISO 4217-style currency metadata used by exact monetary calculations.
///
/// Packs supply the supported fraction digit count. Do not infer it from
/// locale, since the same currency can be displayed in multiple locales.
final class Currency {
  Currency(this.code, this.fractionDigits) {
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
      throw ArgumentError.value(
        code,
        'code',
        'Expected a three-letter currency code',
      );
    }
    if (fractionDigits < 0 || fractionDigits > 3) {
      throw RangeError.range(fractionDigits, 0, 3, 'fractionDigits');
    }
  }

  final String code;
  final int fractionDigits;

  @override
  bool operator ==(Object other) =>
      other is Currency &&
      other.code == code &&
      other.fractionDigits == fractionDigits;

  @override
  int get hashCode => Object.hash(code, fractionDigits);

  @override
  String toString() => code;
}

enum RoundingMode { halfUp, halfEven }

/// Monetary amount in minor units. It never uses floating-point arithmetic.
///
/// The signed 64-bit bounds match SQLite INTEGER storage. Arithmetic is
/// performed with BigInt first so overflow is rejected, not silently wrapped.
final class Money {
  Money(this.minorUnits, this.currency) {
    _requireInt64(BigInt.from(minorUnits));
  }

  factory Money.fromDecimal(String value, Currency currency) {
    final match = RegExp(r'^(-?)(\d+)(?:\.(\d+))?$').firstMatch(value);
    if (match == null) {
      throw FormatException(
        'Expected a decimal amount without separators',
        value,
      );
    }
    final fraction = match.group(3) ?? '';
    if (fraction.length > currency.fractionDigits) {
      throw FormatException(
        'Too many fraction digits for ${currency.code}',
        value,
      );
    }
    final digits = currency.fractionDigits;
    final scale = BigInt.from(10).pow(digits);
    final whole = BigInt.parse(match.group(2)!);
    final padded = fraction.padRight(digits, '0');
    final minor =
        whole * scale + (padded.isEmpty ? BigInt.zero : BigInt.parse(padded));
    final signed = match.group(1) == '-' ? -minor : minor;
    return Money(_requireInt64(signed), currency);
  }

  static final BigInt _minInt64 = -(BigInt.one << 63);
  static final BigInt _maxInt64 = (BigInt.one << 63) - BigInt.one;

  static int _requireInt64(BigInt value) {
    if (value < _minInt64 || value > _maxInt64) {
      throw RangeError(
        'minorUnits=$value is outside the SQLite signed 64-bit range',
      );
    }
    return value.toInt();
  }

  final int minorUnits;
  final Currency currency;

  Money operator +(Money other) {
    _requireSameCurrency(other);
    return Money(
      _requireInt64(BigInt.from(minorUnits) + BigInt.from(other.minorUnits)),
      currency,
    );
  }

  Money operator -(Money other) {
    _requireSameCurrency(other);
    return Money(
      _requireInt64(BigInt.from(minorUnits) - BigInt.from(other.minorUnits)),
      currency,
    );
  }

  Money times(int multiplier) => Money(
    _requireInt64(BigInt.from(minorUnits) * BigInt.from(multiplier)),
    currency,
  );

  /// Rounds an amount to the nearest cash denomination expressed in minor
  /// units. Half-up rounds ties away from zero; half-even uses the even
  /// quotient. This is *not* a tax calculation or currency conversion.
  Money roundCash(int increment, {RoundingMode mode = RoundingMode.halfUp}) {
    if (increment <= 0) {
      throw RangeError.value(increment, 'increment', 'Must be positive');
    }
    final value = BigInt.from(minorUnits);
    final step = BigInt.from(increment);
    final magnitude = value.abs();
    final quotient = magnitude ~/ step;
    final remainder = magnitude.remainder(step);
    final twice = remainder * BigInt.from(2);
    final roundUp =
        twice > step ||
        (twice == step && (mode == RoundingMode.halfUp || quotient.isOdd));
    final rounded = (quotient + (roundUp ? BigInt.one : BigInt.zero)) * step;
    return Money(
      _requireInt64(value.isNegative ? -rounded : rounded),
      currency,
    );
  }

  String toDecimalString() {
    final negative = minorUnits < 0;
    final magnitude = BigInt.from(minorUnits).abs();
    final scale = BigInt.from(10).pow(currency.fractionDigits);
    final whole = magnitude ~/ scale;
    final fraction = magnitude.remainder(scale);
    final prefix = negative ? '-' : '';
    if (currency.fractionDigits == 0) return '$prefix$whole';
    return '$prefix$whole.${fraction.toString().padLeft(currency.fractionDigits, '0')}';
  }

  void _requireSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Cannot operate on different currencies or scales');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minorUnits == minorUnits &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(minorUnits, currency);

  @override
  String toString() => '${currency.code} ${toDecimalString()}';
}
