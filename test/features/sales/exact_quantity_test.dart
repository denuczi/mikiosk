import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/price_calculation.dart';

void main() {
  test(
    'measured selling units retain exact thousandths and per-unit pricing',
    () {
      final price = Money(2000, Currency('USD', 2));
      for (final unit in QuantityUnit.values.where(
        (unit) => unit != QuantityUnit.each,
      )) {
        final quantity = ExactQuantity.parse('2,375', unit);
        expect(quantity.steps, 2375);
        expect(QuantityUnit.fromCode(unit.code), unit);
        expect(PricingMath.extendedPrice(price, quantity).minorUnits, 4750);
        expect(
          () => ExactQuantity.parse('0.0001', unit),
          throwsFormatException,
        );
      }
    },
  );

  final currency = Currency('USD', 2);

  test('whole pieces reject fractions and zero', () {
    expect(ExactQuantity.parse('2', QuantityUnit.each).steps, 2);
    for (final invalid in ['0', '1.5', '-1', '100000', '1e2']) {
      expect(
        () => ExactQuantity.parse(invalid, QuantityUnit.each),
        throwsA(isA<Object>()),
      );
    }
  });

  test('weight and volume accept exact thousandths without floating point', () {
    expect(ExactQuantity.parse('0,250', QuantityUnit.kilogram).steps, 250);
    expect(ExactQuantity.parse('1.005', QuantityUnit.liter).steps, 1005);
    expect(ExactQuantity(5, QuantityUnit.liter).toDecimalString(), '0.005');
    for (final invalid in ['0', '0.000', '1.2345', '-1.000', '100000']) {
      expect(
        () => ExactQuantity.parse(invalid, QuantityUnit.kilogram),
        throwsA(isA<Object>()),
      );
    }
  });

  test('fractional extended price rounds half-up once per line', () {
    final cent = Money(1, currency);
    expect(
      PricingMath.extendedPrice(
        cent,
        ExactQuantity(499, QuantityUnit.kilogram),
      ).minorUnits,
      0,
    );
    expect(
      PricingMath.extendedPrice(
        cent,
        ExactQuantity(500, QuantityUnit.kilogram),
      ).minorUnits,
      1,
    );
    expect(
      PricingMath.extendedPrice(
        Money(3250, currency),
        ExactQuantity(250, QuantityUnit.kilogram),
      ).minorUnits,
      813,
    );
  });

  test('measured snapshot persists on re-add and reprices only explicitly', () {
    CatalogItem product(
      int price, {
      QuantityUnit unit = QuantityUnit.kilogram,
    }) => CatalogItem(
      id: 'product',
      name: 'Coffee beans',
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
      price: Money(price, currency),
      unit: unit,
    );
    final first = DraftCart(currency: currency)
        .add(product(1200))
        .withQuantity('product', 250);
    expect(first.subtotal.minorUnits, 300);
    final catalogChanged = first.add(product(3000));
    expect(catalogChanged.lines['product']!.unitPrice.minorUnits, 1200);
    expect(catalogChanged.lines['product']!.exactQuantity.display, '1.250 kg');
    final repriced = first.repriceLine(product(3000));
    expect(repriced.lines['product']!.exactQuantity.steps, 250);
    expect(repriced.subtotal.minorUnits, 750);
    expect(
      () => first.repriceLine(product(3000, unit: QuantityUnit.liter)),
      throwsStateError,
    );
  });

  test('overflow cannot commit an invalid quantity or cart', () {
    final item = CatalogItem(
      id: 'p',
      name: 'Expensive',
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
      price: Money(1 << 60, currency),
      unit: QuantityUnit.kilogram,
    );
    final draft = DraftCart(currency: currency).add(item);
    expect(() => draft.withQuantity('p', 99999000), throwsRangeError);
    expect(draft.lines['p']!.quantity, 1000);
  });
}
