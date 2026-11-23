import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/promotions/domain/promotion_rule.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';
import 'package:kiosk_pos/features/sales/domain/price_calculation.dart';
import 'package:kiosk_pos/features/taxes/domain/tax_preview.dart';
import 'package:kiosk_pos/features/taxes/domain/tax_rule.dart';

void main() {
  final currency = Currency('USD', 2);

  CatalogItem product(String id, int minor, {String? category}) => CatalogItem(
    id: id,
    name: id,
    price: Money(minor, currency),
    categoryId: category,
    barcode: null,
    isActive: true,
    rowVersion: 1,
  );

  TaxRule rule(
    String id, {
    TaxScope scope = TaxScope.order,
    String? targetId,
    TaxMode mode = TaxMode.added,
    int rate = 2100,
    bool active = true,
  }) => TaxRule(
    id: id,
    name: id,
    scope: scope,
    targetId: targetId,
    mode: mode,
    rateBasisPoints: rate,
    active: active,
    rowVersion: 1,
  );

  PromotionQuote base(DraftCart cart) =>
      PromotionQuote(discount: Money(0, currency), total: cart.total);

  test('21 percent added to 1000 increases the estimate to 1210', () {
    final cart = DraftCart(currency: currency).add(product('milk', 100000));
    final quote = TaxPreviewEngine.quote(cart, base(cart), [rule('IVA')]);
    expect(quote.added.minorUnits, 21000);
    expect(quote.included.minorUnits, 0);
    expect(quote.total.minorUnits, 121000);
    expect(quote.lines.single.rule.name, 'IVA');
    expect(quote.lines.single.amount.minorUnits, 21000);
  });

  test('included 21 percent is disclosed but does not increase 1210', () {
    final cart = DraftCart(currency: currency).add(product('milk', 121000));
    final quote = TaxPreviewEngine.quote(cart, base(cart), [
      rule('IVA', mode: TaxMode.included),
    ]);
    expect(quote.included.minorUnits, 21000);
    expect(quote.added.minorUnits, 0);
    expect(quote.total.minorUnits, 121000);
  });

  test('tax applies after manual line and order discounts', () {
    final cart = DraftCart(currency: currency)
        .add(product('milk', 100000))
        .withLineOptions('milk', quantity: 1, discount: DiscountRate(2000))
        .withOrderDiscount(DiscountRate(1000));
    final quote = TaxPreviewEngine.quote(cart, base(cart), [rule('IVA')]);
    expect(cart.total.minorUnits, 72000);
    expect(quote.added.minorUnits, 15120);
    expect(quote.total.minorUnits, 87120);
  });

  test(
    'coupon discount is allocated before tax, without double-discounting',
    () {
      final cart = DraftCart(currency: currency)
          .add(product('milk', 100000, category: 'dairy'))
          .add(product('bread', 50000, category: 'bakery'))
          .withOrderDiscount(DiscountRate(1000));
      final coupon = PromotionRule(
        id: 'coupon',
        name: 'Coupon',
        scope: PromotionScope.category,
        targetId: 'dairy',
        kind: PromotionKind.fixed,
        value: 5000,
        currency: currency,
        minimumSubtotalMinor: 0,
        active: true,
        rowVersion: 1,
        code: 'DAIRY',
      );
      final promotion = PromotionEngine.quote(
        cart,
        [coupon],
        couponCode: 'DAIRY',
        nowUtcMs: 0,
      );
      expect(promotion.total.minorUnits, 130000);
      final quote = TaxPreviewEngine.quote(cart, promotion, [rule('IVA')]);
      expect(quote.added.minorUnits, 27300);
      expect(quote.total.minorUnits, 157300);
    },
  );

  test('product overrides category and order without stacking', () {
    final cart = DraftCart(currency: currency)
        .add(product('milk', 100000, category: 'dairy'))
        .add(product('bread', 200000, category: 'bakery'));
    final quote = TaxPreviewEngine.quote(cart, base(cart), [
      rule('general'),
      rule('dairy', scope: TaxScope.category, targetId: 'dairy', rate: 1000),
      rule('milk', scope: TaxScope.product, targetId: 'milk', rate: 500),
    ]);
    expect(quote.added.minorUnits, 47000);
    expect(quote.lines.length, 2);
    expect(
      quote.lines.map((line) => line.rule.id),
      containsAll(['general', 'milk']),
    );
  });

  test('zero-rate exemption overrides a general rate', () {
    final cart = DraftCart(currency: currency)
        .add(product('milk', 100000, category: 'dairy'));
    final quote = TaxPreviewEngine.quote(cart, base(cart), [
      rule('general'),
      rule('exempt', scope: TaxScope.category, targetId: 'dairy', rate: 0),
    ]);
    expect(quote.added.minorUnits, 0);
    expect(quote.total.minorUnits, 100000);
    expect(quote.lines.single.rule.id, 'exempt');
  });

  test('two applicable rules at the same scope are rejected', () {
    final cart = DraftCart(currency: currency).add(product('milk', 100000));
    expect(
      () => TaxPreviewEngine.quote(cart, base(cart), [
        rule('IVA'),
        rule('second'),
      ]),
      throwsA(
        isA<TaxPreviewException>().having(
          (error) => error.reason,
          'reason',
          TaxPreviewFailure.overlappingRules,
        ),
      ),
    );
  });

  test('invalid rules and inconsistent promotions fail closed', () {
    final cart = DraftCart(currency: currency).add(product('milk', 100000));
    expect(
      () =>
          TaxPreviewEngine.quote(cart, base(cart), [rule('bad', rate: 10001)]),
      throwsA(isA<TaxPreviewException>()),
    );
    expect(
      () => TaxPreviewEngine.quote(
        cart,
        PromotionQuote(discount: Money(1000, currency), total: cart.total),
        [rule('IVA')],
      ),
      throwsA(isA<TaxPreviewException>()),
    );
  });

  test('inactive or non-applicable rules do not change the total', () {
    final cart = DraftCart(currency: currency).add(product('milk', 100000));
    final quote = TaxPreviewEngine.quote(cart, base(cart), [
      rule('inactive', active: false),
      rule('other-product', scope: TaxScope.product, targetId: 'bread'),
    ]);
    expect(quote.hasRules, false);
    expect(quote.total, cart.total);
  });

  test('allocation is stable irrespective of cart insertion order', () {
    final a = product('a', 103);
    final b = product('b', 107);
    final first = DraftCart(currency: currency)
        .add(a)
        .add(b)
        .withOrderDiscount(DiscountRate(3333));
    final reversed = DraftCart(currency: currency)
        .add(b)
        .add(a)
        .withOrderDiscount(DiscountRate(3333));
    final expected = TaxPreviewEngine.quote(first, base(first), [rule('VAT')]);
    final actual = TaxPreviewEngine.quote(reversed, base(reversed), [
      rule('VAT'),
    ]);
    expect(actual.total, expected.total);
    expect(actual.added, expected.added);
  });

  test('added taxes cannot silently overflow signed 64-bit amounts', () {
    final cart = DraftCart(currency: currency)
        .add(product('huge', 9223372036854775800));
    expect(
      () => TaxPreviewEngine.quote(cart, base(cart), [rule('IVA')]),
      throwsRangeError,
    );
  });
}
