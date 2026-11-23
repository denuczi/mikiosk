import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';

void main() {
  final ars = Currency('ARS', 2);
  final jpy = Currency('JPY', 0);
  final kwd = Currency('KWD', 3);

  group('Money decimal parsing', () {
    test('parses exact decimal strings, not floating-point amounts', () {
      expect(Money.fromDecimal('123.45', ars).minorUnits, 12345);
      expect(Money.fromDecimal('-0.05', ars).minorUnits, -5);
      expect(Money.fromDecimal('23.1', ars).toDecimalString(), '23.10');
      expect(Money.fromDecimal('9', jpy).toDecimalString(), '9');
      expect(Money.fromDecimal('5.001', kwd).minorUnits, 5001);
    });

    test('rejects extra precision and decimal separators', () {
      expect(() => Money.fromDecimal('0.001', ars), throwsFormatException);
      expect(() => Money.fromDecimal('2,50', ars), throwsFormatException);
      expect(() => Money.fromDecimal('1.0', jpy), throwsFormatException);
      expect(() => Money.fromDecimal(' 5', ars), throwsFormatException);
    });

    test('protects the SQLite signed 64-bit range', () {
      expect(
        Money.fromDecimal('92233720368547758.07', ars).minorUnits,
        9223372036854775807,
      );
      expect(
        () => Money.fromDecimal('92233720368547758.08', ars),
        throwsRangeError,
      );
      expect(
        () => Money.fromDecimal('-92233720368547758.09', ars),
        throwsRangeError,
      );
      expect(
        Money.fromDecimal('-92233720368547758.08', ars).minorUnits,
        -9223372036854775808,
      );
      expect(
        () => Money.fromDecimal('999999999999999999999999999999999999', ars),
        throwsRangeError,
      );
    });

    test('supports fractional units for configured currencies only', () {
      expect(() => Currency('arS', 2), throwsArgumentError);
      expect(() => Currency('USD', 4), throwsRangeError);
    });
  });

  group('Money arithmetic', () {
    test('adds and subtracts within one currency', () {
      expect((Money(200, ars) + Money(345, ars)).minorUnits, 545);
      expect((Money(200, ars) - Money(345, ars)).minorUnits, -145);
      expect(Money(11, ars).times(-3).minorUnits, -33);
    });

    test('does not mix currencies or fraction-digit metadata', () {
      expect(() => Money(1, ars) + Money(1, jpy), throwsArgumentError);
      expect(
        () => Money(1, ars) + Money(1, Currency('ARS', 3)),
        throwsArgumentError,
      );
    });

    test('rejects overflow in multiplication and addition', () {
      expect(
        () => Money(9223372036854775807, ars) + Money(1, ars),
        throwsRangeError,
      );
      expect(() => Money(9223372036854775807, ars).times(2), throwsRangeError);
      expect(
        () => Money(-9223372036854775808, ars) - Money(1, ars),
        throwsRangeError,
      );
    });
  });

  group('Cash rounding', () {
    test('half-up rounds a tie away from zero', () {
      expect(Money(15, ars).roundCash(10).minorUnits, 20);
      expect(Money(-15, ars).roundCash(10).minorUnits, -20);
      expect(Money(14, ars).roundCash(10).minorUnits, 10);
    });

    test('half-even rounds tied quotient to the even integer', () {
      expect(
        Money(15, ars).roundCash(10, mode: RoundingMode.halfEven).minorUnits,
        20,
      );
      expect(
        Money(25, ars).roundCash(10, mode: RoundingMode.halfEven).minorUnits,
        20,
      );
      expect(
        Money(-25, ars).roundCash(10, mode: RoundingMode.halfEven).minorUnits,
        -20,
      );
    });

    test('rejects invalid increments', () {
      expect(() => Money(10, ars).roundCash(0), throwsRangeError);
    });
  });
}
