import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';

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

  test('inactive products and negative quantity are blocked', () {
    expect(
      () => DraftCart(currency: usd).add(item(active: false)),
      throwsStateError,
    );
    final draft = DraftCart(currency: usd).add(item());
    expect(() => draft.withQuantity('item-1', -1), throwsRangeError);
  });
}
