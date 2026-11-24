import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/presentation/money_display.dart';

void main() {
  final usd = Currency('USD', 2);
  final ars = Currency('ARS', 2);
  final jpy = Currency('JPY', 0);
  final es = MoneyDisplay.forLocale('es');
  final en = MoneyDisplay.forLocale('en');

  test(
    'Spanish groups thousands and separates cents without double conversion',
    () {
      expect(es.format(Money(300000, usd)), r'$ 3.000,00');
      expect(es.format(Money(123456789, ars)), r'$ 1.234.567,89');
      expect(es.format(Money(-123456, usd)), r'-$ 1.234,56');
      expect(es.format(Money(1, usd)), r'$ 0,01');
      expect(es.format(Money(0, usd)), r'$ 0,00');
      expect(
        es.format(Money(9223372036854775807, ars)),
        r'$ 92.233.720.368.547.758,07',
      );
    },
  );

  test('English groups and decimalizes independently of ISO currency code', () {
    expect(en.format(Money(300000, usd)), r'$ 3,000.00');
    expect(en.format(Money(123456789, ars)), r'$ 1,234,567.89');
    expect(en.format(Money(123456, jpy)), '¥ 123,456');
    expect(Money(300000, usd).toString(), 'USD 3000.00');
  });

  test(
    'canonical input accepts grouping, local commas and legacy dot cents',
    () {
      expect(es.canonicalPrice('3.000,50', usd), '3000.50');
      expect(es.canonicalPrice('3000,50', usd), '3000.50');
      expect(es.canonicalPrice('3.49', usd), '3.49');
      expect(es.canonicalPrice('1.234', usd), '1234');
      expect(en.canonicalPrice('1,234.50', usd), '1234.50');
      expect(en.canonicalPrice('1234.50', usd), '1234.50');
      expect(es.canonicalPrice('1.234', jpy), '1234');
    },
  );

  test(
    'ambiguous or malformed prices are rejected, never silently truncated',
    () {
      for (final value in <String>[
        '1.23.4,50',
        '1.234,567',
        '1,2,3',
        r'$ 3.000,00',
        '1 000,00',
        '1.234.56',
        '-3,00',
        '1.234,',
        '',
      ]) {
        expect(
          () => es.canonicalPrice(value, usd),
          throwsFormatException,
          reason: value,
        );
      }
      expect(() => es.canonicalPrice('1,23', jpy), throwsFormatException);
    },
  );
  test(
    'regional currency symbols and precision are independent of language',
    () {
      expect(es.format(Money(123456, Currency('PEN', 2))), 'S/ 1.234,56');
      expect(es.format(Money(123456, Currency('PYG', 0))), '₲ 123.456');
      expect(es.format(Money(123456, Currency('EUR', 2))), '€ 1.234,56');
    },
  );
}
