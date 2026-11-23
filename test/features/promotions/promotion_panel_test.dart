import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/promotions/domain/promotion_rule.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';
import 'package:kiosk_pos/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:kiosk_pos/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final currency = Currency('USD', 2);

  ValueNotifier<DraftCart> createCart() => ValueNotifier<DraftCart>(
    DraftCart(currency: currency).add(
      CatalogItem(
        id: 'milk',
        name: 'Milk',
        price: Money(100000, currency),
        categoryId: 'dairy',
        barcode: null,
        isActive: true,
        rowVersion: 1,
      ),
    ),
  );

  Widget cartPanel({
    required ValueNotifier<DraftCart> cart,
    required VoidCallback onCouponApply,
  }) {
    return MaterialApp(
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: DraftCartPanel(
          cart: cart,
          onQuantityChanged: (id, qty) {
            cart.value = cart.value.withQuantity(id, qty);
          },
          onLineEdit: (_) {},
          onOrderDiscountEdit: () {},
          onClear: () {},
          showClose: false,
          onCouponApply: onCouponApply,
          promotionRules: [
            PromotionRule(
              id: 'auto',
              name: 'Descuento del día',
              scope: PromotionScope.category,
              targetId: 'dairy',
              kind: PromotionKind.percentage,
              value: 1000,
              currency: currency,
              minimumSubtotalMinor: 0,
              active: true,
              rowVersion: 1,
            ),
          ],
        ),
      ),
    );
  }

  testWidgets(
    'automatic promotion shows an explicit discount and correct total',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 920));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final cart = createCart();
      addTearDown(cart.dispose);
      await tester.pumpWidget(cartPanel(cart: cart, onCouponApply: () {}));
      await tester.pump();

      final total = find.byKey(const Key('cart-estimated-total-amount'));
      expect(total, findsOneWidget);
      expect(tester.widget<Text>(total).data, r'$ 900,00');
      expect(find.text('Promoción'), findsOneWidget);
      expect(
        find.text('Promoción aplicada: Descuento del día'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('coupon action is reachable in a narrow cart without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var couponOpened = false;
    final cart = createCart();
    addTearDown(cart.dispose);
    await tester.pumpWidget(
      cartPanel(cart: cart, onCouponApply: () => couponOpened = true),
    );
    await tester.pump();

    final coupon = find.byKey(const Key('coupon-apply-button'));
    await tester.scrollUntilVisible(coupon, 120, maxScrolls: 24);
    await tester.pump();
    expect(coupon, findsOneWidget);
    await tester.tap(coupon);
    await tester.pump();
    expect(couponOpened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
