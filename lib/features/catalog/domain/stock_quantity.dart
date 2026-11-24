import '../../../core/domain/quantity.dart';

/// Exact inventory quantity, including zero. The selling unit determines the
/// precision; no floating-point conversion or implicit unit conversion.
abstract final class StockQuantity {
  static int parse(String raw, QuantityUnit unit) {
    final value = raw.trim();
    if (RegExp(r'^0{1,5}(?:[.,]0{1,3})?$').hasMatch(value) &&
        (unit != QuantityUnit.each || !value.contains(RegExp(r'[.,]')))) {
      return 0;
    }
    return ExactQuantity.parse(value, unit).steps;
  }

  static bool valid(int steps, QuantityUnit unit) =>
      steps >= 0 && steps <= 99999 * unit.scale;

  static String decimal(int steps, QuantityUnit unit) =>
      unit == QuantityUnit.each
      ? '$steps'
      : '${steps ~/ unit.scale}.${(steps % unit.scale).toString().padLeft(3, '0')}';
}
