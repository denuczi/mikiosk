import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/stock_quantity.dart';

void main() {
  test('stock supports zero and exact whole or measured quantities', () {
    expect(StockQuantity.parse('0', QuantityUnit.each), 0);
    expect(StockQuantity.parse('42', QuantityUnit.each), 42);
    expect(StockQuantity.parse('0,000', QuantityUnit.kilogram), 0);
    expect(StockQuantity.parse('2,375', QuantityUnit.kilogram), 2375);
    expect(StockQuantity.parse('0.001', QuantityUnit.liter), 1);
    expect(StockQuantity.decimal(2375, QuantityUnit.kilogram), '2.375');
  });

  test(
    'negative, fractional pieces, excessive precision and overflow fail',
    () {
      for (final value in ['-1', '1.5', '100000', '1e3', '', '0.0']) {
        expect(
          () => StockQuantity.parse(value, QuantityUnit.each),
          throwsA(isA<FormatException>()),
        );
      }
      expect(
        () => StockQuantity.parse('0.0001', QuantityUnit.liter),
        throwsFormatException,
      );
      expect(StockQuantity.valid(-1, QuantityUnit.each), isFalse);
      expect(StockQuantity.valid(100000000, QuantityUnit.kilogram), isFalse);
    },
  );
}
