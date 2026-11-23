import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';
import 'package:kiosk_pos/features/sales/domain/price_calculation.dart';

void main() {
  final currency = Currency('USD', 2);

  CatalogItem product({int minorUnits = 101, String name = 'Rice'}) =>
      CatalogItem(
        id: 'rice',
        name: name,
        price: Money(minorUnits, currency),
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
      );

  group('discount rate parsing and formatting', () {
    test('accepts decimal point and comma, without binary floating point', () {
      expect(DiscountRate.parse('12.50').basisPoints, 1250);
      expect(DiscountRate.parse(' 12,5 ').basisPoints, 1250);
      expect(DiscountRate.parse('0').basisPoints, 0);
      expect(DiscountRate.parse('100,00').basisPoints, 10000);
      expect(DiscountRate.parse('1.05').toDecimalString(), '1.05');
      expect(DiscountRate.parse('1.50').toDecimalString(), '1.5');
    });

    test('rejects ambiguous, negative, excess precision and overflow', () {
      for (final input in <String>[
        '',
        '-1',
        '100.01',
        '1.234',
        '1,234.00',
        'NaN',
        '1e2',
        '1000',
      ]) {
        expect(
          () => DiscountRate.parse(input),
          throwsA(anyOf(isA<FormatException>(), isA<RangeError>())),
        );
      }
      expect(() => DiscountRate(-1), throwsRangeError);
      expect(() => DiscountRate(10001), throwsRangeError);
    });
  });

  group('exact percentages and taxes', () {
    test('ties are rounded half up or half even explicitly', () {
      final cent = Money(1, currency);
      final half = DiscountRate(5000);
      expect(PricingMath.percentage(cent, half).minorUnits, 1);
      expect(
        PricingMath.percentage(
          cent,
          half,
          rounding: RoundingMode.halfEven,
        ).minorUnits,
        0,
      );
    });

    test('added and included 21 percent produce the correct breakdown', () {
      final added = PricingMath.tax(
        Money(10000, currency),
        rateBasisPoints: 2100,
        treatment: TaxTreatment.added,
      );
      expect(added.net.minorUnits, 10000);
      expect(added.tax.minorUnits, 2100);
      expect(added.total.minorUnits, 12100);

      final included = PricingMath.tax(
        Money(12100, currency),
        rateBasisPoints: 2100,
        treatment: TaxTreatment.included,
      );
      expect(included.net.minorUnits, 10000);
      expect(included.tax.minorUnits, 2100);
      expect(included.total.minorUnits, 12100);
    });

    test('supports zero rate and rejects impossible configuration', () {
      final quote = PricingMath.tax(
        Money(123, currency),
        rateBasisPoints: 0,
        treatment: TaxTreatment.added,
      );
      expect(quote.tax.minorUnits, 0);
      expect(quote.total.minorUnits, 123);
      expect(
        () => PricingMath.tax(
          Money(100, currency),
          rateBasisPoints: -1,
          treatment: TaxTreatment.added,
        ),
        throwsRangeError,
      );
      expect(
        () => PricingMath.tax(
          Money(100, currency),
          rateBasisPoints: 100001,
          treatment: TaxTreatment.added,
        ),
        throwsRangeError,
      );
    });

    test('tax does not silently overflow the SQLite 64-bit range', () {
      final max = Money(9223372036854775807, currency);
      expect(
        () => PricingMath.tax(
          max,
          rateBasisPoints: 10000,
          treatment: TaxTreatment.added,
        ),
        throwsRangeError,
      );
      final included = PricingMath.tax(
        max,
        rateBasisPoints: 10000,
        treatment: TaxTreatment.included,
      );
      expect(included.total, max);
    });
  });

  group('non-fiscal draft totals', () {
    test(
      'line and order discounts are compounded, not added as percentages',
      () {
        final initial = DraftCart(currency: currency).add(product());
        final edited = initial.withLineOptions(
          'rice',
          quantity: 3,
          discount: DiscountRate(1000),
        );
        final cart = edited.withOrderDiscount(DiscountRate(2000));
        final amounts = cart.priceBreakdown;
        expect(amounts.subtotal.minorUnits, 303);
        expect(amounts.lineDiscount.minorUnits, 30);
        expect(amounts.orderDiscount.minorUnits, 55);
        expect(amounts.total.minorUnits, 218);
        expect(cart.total.minorUnits, 218);
        expect(initial.subtotal.minorUnits, 101); // Immutable draft.
      },
    );

    test('a zero or full discount cannot produce negative totals', () {
      final cart = DraftCart(currency: currency).add(product());
      expect(cart.withOrderDiscount(DiscountRate.zero).total.minorUnits, 101);
      expect(cart.withOrderDiscount(DiscountRate(10000)).total.minorUnits, 0);
      expect(
        cart
            .withLineOptions('rice', quantity: 1, discount: DiscountRate(10000))
            .total
            .minorUnits,
        0,
      );
    });

    test('a catalog price change cannot modify an existing line snapshot', () {
      final cart = DraftCart(currency: currency).add(product());
      final modified = cart.withLineOptions(
        'rice',
        quantity: 2,
        discount: DiscountRate(500),
      );
      final updatedItem = product(minorUnits: 999, name: 'Rice updated');
      final next = modified.add(updatedItem);
      expect(next.lines['rice']!.unitPrice.minorUnits, 101);
      expect(next.lines['rice']!.name, 'Rice');
      expect(next.lines['rice']!.discount.basisPoints, 500);
      expect(next.unitCount, 3);
    });

    test(
      'invalid quantities and overflow leave the original cart unchanged',
      () {
        final cart = DraftCart(currency: currency).add(product());
        expect(
          () => cart.withLineOptions(
            'rice',
            quantity: -1,
            discount: DiscountRate.zero,
          ),
          throwsRangeError,
        );
        expect(
          () => cart.withLineOptions(
            'rice',
            quantity: 100000,
            discount: DiscountRate.zero,
          ),
          throwsRangeError,
        );
        expect(cart.lines['rice']!.quantity, 1);
        expect(
          () =>
              DraftCart(currency: currency)
                  .add(product(minorUnits: 9223372036854775807))
                  .withQuantity('rice', 2),
          throwsRangeError,
        );
      },
    );

    test('clearing resets global and per-line discounts', () {
      final cart = DraftCart(currency: currency)
          .add(product())
          .withLineOptions('rice', quantity: 2, discount: DiscountRate(1000))
          .withOrderDiscount(DiscountRate(1000));
      final empty = cart.clear();
      expect(empty.isEmpty, isTrue);
      expect(empty.total.minorUnits, 0);
      expect(empty.orderDiscount.basisPoints, 0);
      expect(cart.isEmpty, isFalse);
    });
  });
}
