import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/money.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/sales/domain/draft_cart.dart';
import 'package:kiosk_pos/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:kiosk_pos/features/taxes/domain/tax_rule.dart';
import 'package:kiosk_pos/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final currency = Currency('USD', 2);

  TaxRule tax({TaxMode mode = TaxMode.added, String id = 'iva'}) => TaxRule(
    id: id,
    name: 'IVA',
    scope: TaxScope.order,
    mode: mode,
    rateBasisPoints: 2100,
    active: true,
    rowVersion: 1,
  );

  ValueNotifier<DraftCart> cart() => ValueNotifier(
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

  Future<void> mount(
    WidgetTester tester,
    ValueNotifier<DraftCart> draft, {
    required List<TaxRule> rules,
    Size viewport = const Size(430, 720),
    bool ready = true,
  }) async {
    await tester.binding.setSurfaceSize(viewport);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SizedBox(
            width: viewport.width,
            height: viewport.height,
            child: DraftCartPanel(
              cart: draft,
              onQuantityChanged: (id, qty) =>
                  draft.value = draft.value.withQuantity(id, qty),
              onLineEdit: (_) {},
              onOrderDiscountEdit: () {},
              onClear: () => draft.value = draft.value.clear(),
              showClose: false,
              taxRules: rules,
              taxRulesReady: ready,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('IVA added appears in non-fiscal estimate and count updates', (
    tester,
  ) async {
    final draft = cart();
    addTearDown(draft.dispose);
    await mount(tester, draft, rules: [tax()]);
    expect(find.byKey(const Key('cart-item-count')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('cart-item-count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    final total = find.byKey(const Key('cart-estimated-total-amount'));
    await tester.scrollUntilVisible(total, 140, maxScrolls: 24);
    await tester.pump();
    final taxRow = find.byKey(const Key('cart-tax-line-iva'));
    expect(tester.widget<Text>(taxRow).data, r'$ 210,00');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('cart-estimated-total-amount')))
          .data,
      r'$ 1.210,00',
    );
    draft.value = draft.value.withQuantity('milk', 2);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const Key('cart-item-count')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(total, 140, maxScrolls: 24);
    await tester.pump();
    expect(tester.widget<Text>(total).data, r'$ 2.420,00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('included tax is displayed but not added again', (tester) async {
    final draft = cart();
    addTearDown(draft.dispose);
    await mount(tester, draft, rules: [tax(mode: TaxMode.included)]);
    final total = find.byKey(const Key('cart-estimated-total-amount'));
    await tester.scrollUntilVisible(total, 140, maxScrolls: 24);
    await tester.pump();
    expect(tester.widget<Text>(total).data, r'$ 1.000,00');
    expect(find.textContaining('IVA'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow cart scrolls to IVA and total without overflow', (
    tester,
  ) async {
    final draft = cart();
    addTearDown(draft.dispose);
    await mount(tester, draft, rules: [tax()], viewport: const Size(390, 420));
    final total = find.byKey(const Key('cart-estimated-total-amount'));
    await tester.scrollUntilVisible(total, 140, maxScrolls: 24);
    await tester.pump();
    expect(tester.widget<Text>(total).data, r'$ 1.210,00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('overlapping tax settings never show an invented total', (
    tester,
  ) async {
    final draft = cart();
    addTearDown(draft.dispose);
    await mount(
      tester,
      draft,
      rules: [
        tax(),
        tax(id: 'iva2'),
      ],
    );
    final total = find.byKey(const Key('cart-estimated-total-amount'));
    await tester.scrollUntilVisible(total, 140, maxScrolls: 24);
    await tester.pump();
    expect(tester.widget<Text>(total).data, '—');
    expect(find.textContaining('Revisa las reglas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
