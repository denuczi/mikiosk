import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';

void main() {
  final usd = Currency('USD', 2);
  CatalogItem item({bool active = true}) => CatalogItem(
    id: 'item-1',
    name: 'Rice',
    price: Money(175, usd),
    categoryId: null,
    barcode: null,
    isActive: active,
    rowVersion: 1,
  );

  test('adding and removing units uses exact minor-unit arithmetic', () {
    final initial = DraftCart(currency: usd);
    final first = initial.add(item());
    final second = first.add(item());
    expect(initial.isEmpty, isTrue);
    expect(second.unitCount, 2);
    expect(second.subtotal.minorUnits, 350);
    expect(second.withQuantity('item-1', 0).isEmpty, isTrue);
  });

  test('draft line keeps its original price snapshot', () {
    final draft = DraftCart(currency: usd).add(item());
    final edited = CatalogItem(
      id: 'item-1',
      name: 'Rice updated',
      price: Money(999, usd),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 2,
    );
    final updatedCart = draft.add(edited);
    expect(updatedCart.subtotal.minorUnits, 350);
    expect(updatedCart.lines.values.single.name, 'Rice');
  });

  test('measured additions use exact steps and immutable cached totals', () {
    final product = CatalogItem(
      id: 'weight',
      name: 'Rice by weight',
      price: Money(1234, usd),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
      unit: QuantityUnit.kilogram,
    );
    final first = DraftCart(currency: usd).add(product, steps: 250);
    final second = first.add(product, steps: 125);
    expect(first.lines.values.single.quantity, 250);
    expect(first.total.minorUnits, 309);
    expect(second.lines.values.single.quantity, 375);
    expect(second.total.minorUnits, 463);
    expect(second.priceBreakdown, same(second.priceBreakdown));
    expect(() => first.add(product, steps: 0), throwsRangeError);
    expect(() => first.add(product, steps: 99999 * 1000), throwsRangeError);
  });

  test('inactive products and negative quantity are blocked', () {
    expect(
      () => DraftCart(currency: usd).add(item(active: false)),
      throwsStateError,
    );
    final draft = DraftCart(currency: usd).add(item());
    expect(() => draft.withQuantity('item-1', -1), throwsRangeError);
  });
}
