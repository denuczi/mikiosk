import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';
import 'package:kiosk_pos/features/sales/domain/price_calculation.dart';
import 'package:kiosk_pos/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:kiosk_pos/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final currency = Currency('USD', 2);

  CatalogItem product(String id, String name, int priceMinor) => CatalogItem(
    id: id,
    name: name,
    price: Money(priceMinor, currency),
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
  );

  Future<void> mount(
    WidgetTester tester, {
    required ValueNotifier<DraftCart> cart,
    required Size viewport,
    required VoidCallback onDiscount,
    Locale locale = const Locale('es'),
  }) async {
    await tester.binding.setSurfaceSize(viewport);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: viewport.width >= 430 ? 334 : viewport.width,
              height: viewport.height,
              child: DraftCartPanel(
                cart: cart,
                onQuantityChanged: (id, quantity) {
                  cart.value = cart.value.withQuantity(id, quantity);
                },
                onLineEdit: (line) {},
                onOrderDiscountEdit: onDiscount,
                onClear: () => cart.value = cart.value.clear(),
                showClose: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  for (final viewport in [const Size(430, 720), const Size(390, 420)]) {
    testWidgets(
      'draft summary remains scrollable without overflow at $viewport',
      (tester) async {
        final cart = ValueNotifier(
          DraftCart(currency: currency)
              .add(product('1', 'Leche', 200000))
              .add(product('2', 'Dulce de leche', 100000)),
        );
        addTearDown(cart.dispose);
        await mount(tester, cart: cart, viewport: viewport, onDiscount: () {});
        expect(tester.takeException(), isNull);
        final total = find.byKey(const Key('cart-estimated-total-amount'));
        // The summary is a later sliver and may not be built in a short viewport.
        // scrollUntilVisible builds it as the test scrolls, unlike ensureVisible.
        await tester.scrollUntilVisible(total, 160, maxScrolls: 20);
        await tester.pump();
        expect(tester.widget<Text>(total).data, r'$ 3.000,00');
        expect(find.text('Resumen'), findsOneWidget);
        expect(find.text('Impuestos'), findsOneWidget);
        expect(find.text('No configurados'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('order discount stays explicit and invokes the existing action', (
    tester,
  ) async {
    var opened = 0;
    final cart = ValueNotifier(
      DraftCart(currency: currency)
          .add(product('rice', 'Rice', 125))
          .withOrderDiscount(DiscountRate(2000)),
    );
    addTearDown(cart.dispose);
    await mount(
      tester,
      cart: cart,
      viewport: const Size(430, 900),
      locale: const Locale('en'),
      onDiscount: () => opened++,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('cart-estimated-total-amount')))
          .data,
      r'$ 1.00',
    );
    await tester.tap(find.byKey(const Key('order-discount-button')));
    await tester.pump();
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });
}
