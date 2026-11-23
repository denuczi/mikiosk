import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/promotions/domain/promotion_rule.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';
import 'package:kiosk_pos/features/sales/domain/price_calculation.dart';

void main() {
  final currency = Currency('USD', 2);
  final now = DateTime.utc(2026, 11, 22).millisecondsSinceEpoch;

  DraftCart cart() => DraftCart(currency: currency)
      .add(
        CatalogItem(
          id: 'milk',
          name: 'Milk',
          price: Money(10000, currency),
          categoryId: 'dairy',
          barcode: null,
          isActive: true,
          rowVersion: 1,
        ),
      )
      .add(
        CatalogItem(
          id: 'bread',
          name: 'Bread',
          price: Money(5000, currency),
          categoryId: 'bakery',
          barcode: null,
          isActive: true,
          rowVersion: 1,
        ),
      );

  PromotionRule rule({
    String id = 'auto',
    String? code,
    PromotionKind kind = PromotionKind.percentage,
    PromotionScope scope = PromotionScope.order,
    String? target,
    int value = 2000,
    bool active = true,
    int? starts,
    int? ends,
    int minimum = 0,
  }) => PromotionRule(
    id: id,
    name: id,
    scope: scope,
    targetId: target,
    kind: kind,
    value: value,
    currency: currency,
    minimumSubtotalMinor: minimum,
    active: active,
    code: code,
    startsAtUtcMs: starts,
    endsAtUtcMs: ends,
    rowVersion: 1,
  );

  test('automatic percentage applies once, without changing manual prices', () {
    final original = cart();
    final q = PromotionEngine.quote(original, [rule()], nowUtcMs: now);
    expect(q.discount.minorUnits, 3000);
    expect(q.total.minorUnits, 12000);
    expect(original.total.minorUnits, 15000);
  });

  test('best automatic discount wins; rules never stack', () {
    final quote = PromotionEngine.quote(cart(), [
      rule(value: 1000),
      rule(id: 'big', kind: PromotionKind.fixed, value: 5000),
    ], nowUtcMs: now);
    expect(quote.rule!.id, 'big');
    expect(quote.total.minorUnits, 10000);
  });

  test(
    'coupon replaces automatic promotion and invalid coupon never falls back',
    () {
      final rules = [rule(), rule(id: 'coupon', code: 'SAVE10', value: 1000)];
      final applied = PromotionEngine.quote(
        cart(),
        rules,
        nowUtcMs: now,
        couponCode: ' save10 ',
      );
      expect(applied.rule!.id, 'coupon');
      expect(applied.total.minorUnits, 13500);
      final missing = PromotionEngine.quote(
        cart(),
        rules,
        nowUtcMs: now,
        couponCode: 'NOPE',
      );
      expect(missing.rule, isNull);
      expect(missing.total.minorUnits, 15000);
    },
  );

  test(
    'product and category targets use immutable cart category snapshots',
    () {
      final rules = [
        rule(scope: PromotionScope.category, target: 'dairy', value: 5000),
      ];
      expect(
        PromotionEngine.quote(cart(), rules, nowUtcMs: now).discount.minorUnits,
        5000,
      );
      final product = rule(
        scope: PromotionScope.product,
        target: 'bread',
        value: 10000,
      );
      expect(
        PromotionEngine.quote(cart(), [
          product,
        ], nowUtcMs: now).discount.minorUnits,
        5000,
      );
      expect(
        PromotionEngine.quote(cart(), [
          rule(scope: PromotionScope.product, target: 'missing'),
        ], nowUtcMs: now).rule,
        isNull,
      );
    },
  );

  test('fixed amount is capped by the eligible amount and total after manual discounts', () {
    final discounted = cart().withOrderDiscount(DiscountRate(5000));
    final quote = PromotionEngine.quote(discounted, [
      rule(
        kind: PromotionKind.fixed,
        scope: PromotionScope.product,
        target: 'bread',
        value: 999999,
      ),
    ], nowUtcMs: now);
    expect(quote.discount.minorUnits, 2500);
    expect(quote.total.minorUnits, 5000);
  });

  test('order percentage after manual discount never discounts the original subtotal', () {
    final discounted = cart().withOrderDiscount(DiscountRate(5000));
    final quote = PromotionEngine.quote(discounted, [
      rule(value: 10000),
    ], nowUtcMs: now);
    expect(quote.discount.minorUnits, 7500);
    expect(quote.total.minorUnits, 0);
  });

  test('inactive, expired, future, minimum purchase and different currencies are ignored', () {
    final wrongCurrency = PromotionRule(
      id: 'other',
      name: 'other',
      scope: PromotionScope.order,
      kind: PromotionKind.fixed,
      value: 300,
      currency: Currency('ARS', 2),
      minimumSubtotalMinor: 0,
      active: true,
      rowVersion: 1,
    );
    final invalid = [
      rule(active: false),
      rule(id: 'future', starts: now + 100),
      rule(id: 'expired', ends: now),
      rule(id: 'min', minimum: 20000),
      wrongCurrency,
    ];
    final quote = PromotionEngine.quote(cart(), invalid, nowUtcMs: now);
    expect(quote.rule, isNull);
    expect(quote.total.minorUnits, 15000);
  });

  test(
    'validation rejects malformed names, codes, amounts, targets and dates',
    () {
      PromotionInput input({
        String name = 'Test',
        String? code,
        PromotionScope scope = PromotionScope.order,
        String? target,
        int value = 1000,
        int? starts,
        int? ends,
      }) => PromotionInput(
        name: name,
        code: code,
        scope: scope,
        targetId: target,
        kind: PromotionKind.percentage,
        value: value,
        startsAtUtcMs: starts,
        endsAtUtcMs: ends,
      );
      void rejected(PromotionInput candidate) => expect(
        () => validatePromotion(
          candidate,
          id: 'id',
          currency: currency,
          rowVersion: 1,
        ),
        throwsA(isA<PromotionException>()),
      );
      rejected(input(name: ' '));
      rejected(input(code: 'not a code'));
      rejected(input(scope: PromotionScope.product));
      rejected(input(value: 10001));
      rejected(input(starts: 10, ends: 5));
      final normalized = validatePromotion(
        input(code: ' save_10 '),
        id: 'id',
        currency: currency,
        rowVersion: 1,
      );
      expect(normalized.code, 'SAVE_10');
    },
  );
}
