/// The unit in which a product is priced and a draft quantity is expressed.
/// Measured units have 0.001 precision, without implicit conversions.
enum QuantityUnit {
  each('each', 'pc', 1),
  kilogram('kilogram', 'kg', 1000),
  liter('liter', 'L', 1000),
  gram('gram', 'g', 1000),
  pound('pound', 'lb', 1000),
  ounce('ounce', 'oz', 1000),
  milliliter('milliliter', 'mL', 1000),
  usGallon('us_gallon', 'US gal', 1000),
  meter('meter', 'm', 1000),
  centimeter('centimeter', 'cm', 1000);

  const QuantityUnit(this.code, this.symbol, this.scale);

  final String code;
  final String symbol;
  final int scale;

  static QuantityUnit fromCode(String code) => QuantityUnit.values.firstWhere(
    (unit) => unit.code == code,
    orElse: () => throw FormatException('Unknown quantity unit', code),
  );
}

/// Positive, bounded decimal quantity, stored as an exact integer number of
/// base increments (pieces or thousandths of the selected unit).
final class ExactQuantity {
  ExactQuantity(this.steps, this.unit) {
    if (steps < 1 || steps > 99999 * unit.scale) {
      throw RangeError.range(steps, 1, 99999 * unit.scale, 'steps');
    }
  }

  factory ExactQuantity.parse(String raw, QuantityUnit unit) {
    final value = raw.trim();
    final match = RegExp(r'^(\d{1,5})(?:[.,](\d{1,3}))?$').firstMatch(value);
    if (match == null ||
        (unit == QuantityUnit.each && match.group(2) != null)) {
      throw FormatException('Invalid quantity precision', raw);
    }
    final whole = int.parse(match.group(1)!);
    final fraction = match.group(2);
    final steps =
        whole * unit.scale +
        (fraction == null ? 0 : int.parse(fraction.padRight(3, '0')));
    return ExactQuantity(steps, unit);
  }

  final int steps;
  final QuantityUnit unit;

  String toDecimalString() {
    final whole = steps ~/ unit.scale;
    if (unit == QuantityUnit.each) return '$whole';
    final fraction = (steps % unit.scale).toString().padLeft(3, '0');
    return '$whole.$fraction';
  }

  String get display => '${toDecimalString()} ${unit.symbol}';

  @override
  bool operator ==(Object other) =>
      other is ExactQuantity && other.steps == steps && other.unit == unit;

  @override
  int get hashCode => Object.hash(steps, unit);
}
