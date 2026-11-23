import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/sales/presentation/widgets/saved_carts_panel.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  final currency = Currency('USD', 2);
  SavedDraft saved({
    String id = 'saved-1',
    int products = 1,
    bool large = false,
  }) => SavedDraft(
    id: id,
    storeId: 'store-1',
    title: large ? 'A long customer name ' * 6 : 'Morning customer',
    status: DraftStatus.parked,
    cart: DraftCart(
      currency: currency,
      lines: {
        for (var i = 0; i < products; i++)
          'product-$i': DraftCartLine(
            productId: 'product-$i',
            name: large
                ? 'Product $i with a very long descriptive name ' * 3
                : 'Coffee',
            unitPrice: Money(large ? 123456789 : 350, currency),
            quantity: large ? (i == 0 ? 99999000 : 99999) : 1,
            unit: large && i == 0 ? QuantityUnit.kilogram : QuantityUnit.each,
          ),
      },
    ),
    createdAtUtcMs: 1000,
    updatedAtUtcMs: 1000,
    rowVersion: 2,
  );

  Future<void> mount(
    WidgetTester tester, {
    bool canResume = true,
    bool busy = false,
    List<SavedDraft>? drafts,
    Future<bool> Function(SavedDraft)? onResume,
    Future<bool> Function(SavedDraft)? onDiscard,
    VoidCallback? onWorkspaceAction,
    Size size = const Size(800, 650),
    double scale = 1,
    String locale = 'en',
    bool dark = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? PosPalette.dark() : PosPalette.light(),
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Column(
            children: [
              TextButton(
                key: const Key('workspace-action'),
                onPressed: onWorkspaceAction ?? () {},
                child: const Text('Workspace action'),
              ),
              Expanded(
                child: Center(
                  child: SizedBox(
                    width: 600,
                    child: SavedCartsPanel(
                      drafts: drafts ?? [saved()],
                      canResume: canResume,
                      busy: busy,
                      maxListHeight: double.infinity,
                      onResume: onResume ?? (_) async => true,
                      onDiscard: onDiscard ?? (_) async => true,
                      onClose: () {},
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('listing carts leaves the workspace interactive', (tester) async {
    var actions = 0;
    var resumed = 0;
    await mount(
      tester,
      onWorkspaceAction: () => actions++,
      onResume: (_) async {
        resumed++;
        return true;
      },
    );
    expect(find.text('Morning customer'), findsOneWidget);
    expect(find.text('1 product'), findsOneWidget);
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.byKey(const Key('workspace-action')));
    await tester.tap(find.byKey(const Key('resume-saved-cart-saved-1')));
    await tester.pumpAndSettle();
    expect(actions, 1);
    expect(resumed, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inspection uses a scrollable dialog and returns to the list', (
    tester,
  ) async {
    await mount(tester, drafts: [saved(products: 25, large: true)]);
    await tester.tap(find.byKey(const Key('inspect-saved-cart-saved-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-cart-details-dialog')), findsOneWidget);
    expect(find.text('Quantity: 99999.000 kg'), findsOneWidget);
    final scrollable = find.descendant(
      of: find.byKey(const Key('saved-cart-lines-saved-1')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('saved-cart-quantity-product-24')),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Quantity: 99999 pc'), findsWidgets);
    await tester.tap(find.byKey(const Key('close-saved-cart-details')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byKey(const Key('resume-saved-cart-saved-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deletion names the cart and cancellation preserves it', (
    tester,
  ) async {
    var discarded = 0;
    await mount(
      tester,
      onDiscard: (_) async {
        discarded++;
        return true;
      },
    );
    await tester.tap(find.byKey(const Key('delete-saved-cart-saved-1')));
    await tester.pumpAndSettle();
    final dialog = find.byKey(const Key('delete-saved-cart-dialog'));
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.text('Morning customer')),
      findsOneWidget,
    );
    expect(discarded, 0);
    await tester.tap(find.byKey(const Key('cancel-delete-saved-cart')));
    await tester.pumpAndSettle();
    expect(discarded, 0);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Morning customer'), findsOneWidget);
  });

  testWidgets(
    'confirmed deletion runs once and disables actions while pending',
    (tester) async {
      var discarded = 0;
      final pending = Completer<bool>();
      await mount(
        tester,
        onDiscard: (_) {
          discarded++;
          return pending.future;
        },
      );
      await tester.tap(find.byKey(const Key('delete-saved-cart-saved-1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('confirm-delete-saved-cart-saved-1')),
      );
      await tester.pumpAndSettle();
      expect(discarded, 1);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const Key('delete-saved-cart-saved-1')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('resume-saved-cart-saved-1')),
            )
            .onPressed,
        isNull,
      );
      pending.complete(true);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const Key('delete-saved-cart-saved-1')),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an active cart disables resuming but allows inspection', (
    tester,
  ) async {
    await mount(tester, canResume: false);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const Key('resume-saved-cart-saved-1')),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('inspect-saved-cart-saved-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-cart-details-dialog')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed deletion keeps the cart usable', (tester) async {
    await mount(tester, onDiscard: (_) async => false);
    await tester.tap(find.byKey(const Key('delete-saved-cart-saved-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('confirm-delete-saved-cart-saved-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Morning customer'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const Key('delete-saved-cart-saved-1')),
          )
          .onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  for (final locale in ['en', 'es', 'pt']) {
    testWidgets(
      'compact $locale layout handles large text, quantities and many carts',
      (tester) async {
        await mount(
          tester,
          locale: locale,
          dark: true,
          size: const Size(320, 460),
          scale: 1.8,
          drafts: List.generate(
            30,
            (i) => saved(id: 'saved-$i', products: 30, large: true),
          ),
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(
          find.byKey(const Key('inspect-saved-cart-saved-0')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('inspect-saved-cart-saved-0')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('saved-cart-details-dialog')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('close-saved-cart-details')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('delete-saved-cart-saved-0')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('delete-saved-cart-saved-0')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('delete-saved-cart-dialog')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
