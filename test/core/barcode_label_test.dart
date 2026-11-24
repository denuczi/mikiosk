import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/presentation/barcode_label.dart';

void main() {
  test('barcodeLabel prefixes non-empty stored values only', () {
    expect(barcodeLabel(null), isNull);
    expect(barcodeLabel(''), isNull);
    expect(barcodeLabel('4006381333931'), '#4006381333931');
    expect(barcodeLabel('000123'), '#000123');
    expect(barcodeLabel('  spaced  '), '#  spaced  ');
  });
}
