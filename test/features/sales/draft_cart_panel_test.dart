import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/price_calculation.dart';
import 'package:mikiosk/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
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
    VoidCallback? onSave,
    VoidCallback? onClear,
    bool busy = false,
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
                onClear: onClear ?? () => cart.value = cart.value.clear(),
                showClose: false,
                onSave: onSave,
                busy: busy,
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

  testWidgets('cart header save and clear are accessible and distinct', (
    tester,
  ) async {
    var saved = 0;
    var cleared = 0;
    final cart = ValueNotifier(DraftCart(currency: currency));
    addTearDown(cart.dispose);
    await mount(
      tester,
      cart: cart,
      viewport: const Size(430, 800),
      locale: const Locale('en'),
      onDiscount: () {},
      onSave: () => saved++,
      onClear: () => cleared++,
    );
    final save = find.byKey(const Key('park-active-draft'));
    expect(save, findsOneWidget);
    expect(tester.widget<IconButton>(save).tooltip, 'Save cart for later');
    // An empty cart cannot be parked and offers no destructive clear.
    expect(tester.widget<IconButton>(save).onPressed, isNull);
    expect(find.byKey(const Key('clear-cart')), findsNothing);
    cart.value = cart.value.add(product('rice', 'Rice', 125));
    await tester.pump();
    expect(tester.widget<IconButton>(save).onPressed, isNotNull);
    final clear = find.byKey(const Key('clear-cart'));
    expect(clear, findsOneWidget);
    expect(tester.widget<IconButton>(clear).tooltip, 'Clear cart');
    expect(
      tester.widget<IconButton>(clear).color,
      Theme.of(tester.element(clear)).colorScheme.error,
    );
    await tester.tap(save);
    await tester.pump();
    expect(saved, 1);
    await tester.tap(clear);
    await tester.pump();
    expect(cleared, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a busy cart disables save and clear', (tester) async {
    final cart = ValueNotifier(
      DraftCart(currency: currency).add(product('rice', 'Rice', 125)),
    );
    addTearDown(cart.dispose);
    await mount(
      tester,
      cart: cart,
      viewport: const Size(430, 800),
      locale: const Locale('en'),
      onDiscount: () {},
      onSave: () {},
      busy: true,
    );
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('park-active-draft')))
          .onPressed,
      isNull,
    );
    expect(
      tester.widget<IconButton>(find.byKey(const Key('clear-cart'))).onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
}
