/// Exact presentation of stored integer basis points (100 bp = 1 percent).
abstract final class TaxRateLabel {
  static String format(int basisPoints, String decimalSeparator) {
    if (basisPoints < 0 || basisPoints > 10000) {
      throw RangeError.range(basisPoints, 0, 10000);
    }
    final whole = basisPoints ~/ 100;
    final remainder = basisPoints % 100;
    if (remainder == 0) return '$whole';
    final fraction = remainder
        .toString()
        .padLeft(2, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return '$whole$decimalSeparator$fraction';
  }
}
