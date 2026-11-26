import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/sales/presentation/pos_workspace_screen.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:mikiosk/features/sales/presentation/widgets/saved_carts_button.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

import '../../support/catalog_page_fixture.dart';
import '../../support/fake_draft_repository.dart';

void main() {
  final currency = Currency('USD', 2);
  final coffee = CatalogItem(
    stockSteps: 100,
    id: 'coffee',
    name: 'Coffee',
    price: Money(350, currency),
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
  );

  Future<FakeDraftRepository> pumpPos(
    WidgetTester tester, {
    required Size size,
    double scale = 1,
    List<CatalogItem> items = const [],
    bool Function()? cashOpen,
    Future<void> Function()? beforeCashRead,
    int? sessionOpenedAt,
    int? startedAt,
    VoidCallback? onOpenCash,
    VoidCallback? onCatalogRead,
    String? pendingReturnSaleId,
    VoidCallback? onOpenHistory,
    ValueChanged<String>? onResumeReturn,
    Future<CatalogItem?> Function(String)? barcodeLookup,
    FakeDraftRepository? seededDrafts,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final pack = CountryPack.fromJson({
      'schemaVersion': 1,
      'id': 'generic',
      'version': 1,
      'locale': 'en',
      'currency': <String, Object?>{'code': 'USD', 'fractionDigits': 2},
      'receipt': <String, Object?>{'fiscalMode': 'non_fiscal'},
      'taxes': <Object?>[],
      'cashRoundingMinorUnits': 1,
    });
    final store = StoreConfiguration(
      id: '1db18e77-8142-42b7-b3d6-a00be0b2c2ef',
      businessName: 'Corner shop',
      countryPackId: 'generic',
      countryPackVersion: 1,
      currencyCode: 'USD',
      locale: 'en',
      deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
      createdAtUtcMs: 1795262400000,
      updatedAtUtcMs: 1795262400000,
      rowVersion: 1,
    );
    final drafts = seededDrafts ?? FakeDraftRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          countryPackProvider.overrideWithValue(pack),
          if (startedAt != null)
            applicationStartedAtProvider.overrideWithValue(startedAt),
          draftRepositoryProvider.overrideWith((ref) => drafts),
          cashAccessProvider.overrideWith((ref) async {
            await beforeCashRead?.call();
            final currency = ref.watch(countryPackProvider).currency;
            return (
              baseCurrency: currency,
              openCurrency: (cashOpen?.call() ?? true) ? currency : null,
              sessionOpenedAt: sessionOpenedAt,
              availableMinor: 100000,
              pendingReturnSaleId: pendingReturnSaleId,
              pendingCheckout: false,
            );
          }),
          appDatabaseProvider.overrideWith(
            (ref) => throw StateError('POS layout must not open SQLite'),
          ),
          storeConfigurationProvider.overrideWith((ref) async => store),
          promotionRulesProvider.overrideWith(
            (ref) => Stream.value(<PromotionRule>[]),
          ),
          taxRulesProvider.overrideWith((ref) => Stream.value(<TaxRule>[])),
          catalogPageProvider.overrideWith((ref, query) {
            onCatalogRead?.call();
            return fixturePage(items, query);
          }),
          if (barcodeLookup != null)
            catalogBarcodeLookupProvider.overrideWithValue(barcodeLookup),
          catalogStockLookupProvider.overrideWith(
            (ref) =>
                (id) => fixtureStockLookup(items, id),
          ),
          catalogCategoriesProvider.overrideWith(
            (ref) => Stream.value(<ProductCategory>[]),
          ),
          catalogCategoryCountsProvider.overrideWith(
            (ref) => Stream.value(<String, int>{}),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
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
          home: PosWorkspaceScreen(
            store: store,
            onManageProducts: () {},
            onOpenCash: onOpenCash,
            onOpenHistory: onOpenHistory,
            onResumeReturn: onResumeReturn,
            active: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return drafts;
  }

  testWidgets('rapid repeated scans preserve all submissions and focus', (
    tester,
  ) async {
    final firstLookup = Completer<CatalogItem?>();
    final codes = <String>[];
    final drafts = await pumpPos(
      tester,
      size: const Size(1280, 820),
      items: [coffee],
      barcodeLookup: (code) async {
        codes.add(code);
        if (codes.length == 1) return firstLookup.future;
        return coffee;
      },
    );
    final search = find.byKey(const Key('catalog-search'));
    for (var index = 0; index < 3; index++) {
      await tester.enterText(search, '001234');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      final field = tester.widget<TextField>(search);
      expect(field.controller!.text, isEmpty);
      expect(field.focusNode!.hasFocus, isTrue);
    }
    expect(codes, ['001234']);
    expect(drafts.records, isEmpty);
    firstLookup.complete(coffee);
    await tester.pumpAndSettle();
    expect(codes, ['001234', '001234', '001234']);
    expect(drafts.records.values.single.cart.lines['coffee']!.quantity, 3);
    expect(drafts.records.values.single.rowVersion, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stale unmatched scan never overwrites newer search text', (
    tester,
  ) async {
    final lookup = Completer<CatalogItem?>();
    await pumpPos(
      tester,
      size: const Size(1280, 820),
      items: [coffee],
      barcodeLookup: (_) => lookup.future,
    );
    final search = find.byKey(const Key('catalog-search'));
    await tester.enterText(search, 'missing');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.enterText(search, 'Coffee');
    lookup.complete(null);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'Coffee');
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed scan write does not poison the next scan', (
    tester,
  ) async {
    final drafts = FakeDraftRepository()..failWrites = true;
    final firstLookup = Completer<CatalogItem?>();
    var reads = 0;
    await pumpPos(
      tester,
      size: const Size(1280, 820),
      items: [coffee],
      seededDrafts: drafts,
      barcodeLookup: (_) async {
        reads++;
        if (reads == 1) return firstLookup.future;
        drafts.failWrites = false;
        return coffee;
      },
    );
    final search = find.byKey(const Key('catalog-search'));
    for (var index = 0; index < 2; index++) {
      await tester.enterText(search, '001234');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
    }
    firstLookup.complete(coffee);
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(drafts.records.values.single.cart.lines['coffee']!.quantity, 1);
    expect(drafts.records.values.single.rowVersion, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('automatic lock invalidates scans waiting on lookup', (
    tester,
  ) async {
    final lookup = Completer<CatalogItem?>();
    final drafts = await pumpPos(
      tester,
      size: const Size(1280, 820),
      items: [coffee],
      barcodeLookup: (_) => lookup.future,
    );
    final search = find.byKey(const Key('catalog-search'));
    await tester.enterText(search, '001234');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    final pos = tester.state<PosWorkspaceScreenState>(
      find.byType(PosWorkspaceScreen),
    );
    expect(await pos.readyForAccessChange(), isFalse);
    expect(await pos.readyForCurrencyChange(), isFalse);
    expect(await pos.readyForAccessChange(allowPendingCheckout: true), isTrue);
    lookup.complete(coffee);
    await tester.pumpAndSettle();
    expect(drafts.records, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'saved carts load only the selected page and release it on close',
    (tester) async {
      final drafts = FakeDraftRepository();
      for (var index = 0; index < 31; index++) {
        final id = 'cart-$index';
        drafts.records[id] = SavedDraft(
          id: id,
          storeId: '1db18e77-8142-42b7-b3d6-a00be0b2c2ef',
          title: 'Order $index',
          status: DraftStatus.parked,
          cart: DraftCart(currency: currency).add(coffee),
          createdAtUtcMs: index,
          updatedAtUtcMs: index,
          rowVersion: 1,
        );
      }
      await pumpPos(
        tester,
        size: const Size(1280, 820),
        items: [coffee],
        seededDrafts: drafts,
      );
      expect(drafts.parkedCountReads, 1);
      expect(drafts.parkedListReads, 0);
      await tester.tap(find.byKey(const Key('show-parked-drafts')));
      await tester.pumpAndSettle();
      expect(drafts.parkedListReads, 1);
      expect(find.text('Order 30'), findsOneWidget);
      await tester.tap(find.byKey(const Key('catalog-page-next')));
      await tester.pumpAndSettle();
      expect(drafts.parkedListReads, 2);
      expect(find.text('Order 0'), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-saved-cart-cart-0')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('confirm-delete-saved-cart-cart-0')),
      );
      await tester.pumpAndSettle();
      expect(drafts.records.length, 30);
      expect(find.byKey(const Key('catalog-page-next')), findsNothing);
      expect(find.text('Order 30'), findsOneWidget);
      await tester.tap(find.byKey(const Key('close-saved-carts')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('catalog-search')), findsOneWidget);
      await tester.tap(find.byKey(const Key('show-parked-drafts')));
      await tester.pumpAndSettle();
      expect(drafts.parkedListReads, 4);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('recovered cash session can be reviewed or continued', (
    tester,
  ) async {
    var reviews = 0;
    await pumpPos(
      tester,
      size: const Size(1280, 820),
      sessionOpenedAt: 1795262400000,
      startedAt: 1795262500000,
      onOpenCash: () => reviews++,
    );
    expect(find.byKey(const Key('pos-recovered-cash')), findsOneWidget);
    expect(find.byKey(const Key('catalog-search')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pos-recovered-cash-review')));
    expect(reviews, 1);
    await tester.tap(find.byKey(const Key('pos-recovered-cash-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pos-recovered-cash')), findsNothing);
    expect(find.byKey(const Key('catalog-search')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new cash session does not show the recovery notice', (
    tester,
  ) async {
    await pumpPos(
      tester,
      size: const Size(1280, 820),
      sessionOpenedAt: 1795262500001,
      startedAt: 1795262500000,
    );
    expect(find.byKey(const Key('pos-recovered-cash')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'closed drawer hides catalog and carts, then restores the draft',
    (tester) async {
      var open = false;
      var navigation = 0;
      var reads = 0;
      final drafts = await pumpPos(
        tester,
        size: const Size(460, 760),
        scale: 1.5,
        items: [coffee],
        cashOpen: () => open,
        onOpenCash: () => navigation++,
        onCatalogRead: () => reads++,
      );
      expect(find.byKey(const Key('pos-cash-closed')), findsOneWidget);
      expect(find.byKey(const Key('catalog-search')), findsNothing);
      expect(find.byKey(const Key('show-parked-drafts')), findsNothing);
      expect(find.byKey(const Key('add-coffee')), findsNothing);
      expect(reads, 0);
      await tester.tap(find.byKey(const Key('cash-access-action')));
      expect(navigation, 1);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PosWorkspaceScreen)),
      );
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      open = true;
      container.invalidate(cashAccessProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('catalog-search')), findsOneWidget);
      expect(reads, greaterThan(0));
      await tester.tap(find.byKey(const Key('add-coffee')));
      await tester.pumpAndSettle();
      expect(
        drafts.records.values.single.cart.lines.containsKey('coffee'),
        isTrue,
      );
      open = false;
      container.invalidate(cashAccessProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('catalog-search')), findsNothing);
      expect(find.byKey(const Key('show-parked-drafts')), findsNothing);
      expect(
        drafts.records.values.single.cart.lines.containsKey('coffee'),
        isTrue,
      );
      open = true;
      container.invalidate(cashAccessProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('catalog-search')), findsOneWidget);
      expect(
        drafts.records.values.single.cart.lines.containsKey('coffee'),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'checkout refresh retains the catalog until fresh cash access resolves',
    (tester) async {
      Completer<void>? pending;
      var open = true;
      await pumpPos(
        tester,
        size: const Size(1440, 900),
        items: [coffee],
        cashOpen: () => open,
        beforeCashRead: () async {
          await pending?.future;
        },
      );
      await tester.tap(find.byKey(const Key('add-coffee')));
      await tester.pumpAndSettle();
      pending = Completer<void>();
      await tester.tap(find.byKey(const Key('checkout-open')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('catalog-search')), findsOneWidget);
      expect(find.byKey(const Key('add-coffee')), findsOneWidget);
      open = false;
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pos-cash-closed')), findsOneWidget);
      expect(find.byKey(const Key('catalog-search')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pending return takes precedence over closed drawer', (
    tester,
  ) async {
    var navigation = 0;
    await pumpPos(
      tester,
      size: const Size(460, 760),
      cashOpen: () => false,
      pendingReturnSaleId: 'sale-1',
      onOpenHistory: () => navigation++,
    );
    expect(find.text('You have a pending return'), findsOneWidget);
    expect(find.byKey(const Key('catalog-search')), findsNothing);
    await tester.tap(find.byKey(const Key('cash-access-action')));
    expect(navigation, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending return opens the exact sale directly', (tester) async {
    String? resumed;
    await pumpPos(
      tester,
      size: const Size(460, 760),
      cashOpen: () => false,
      pendingReturnSaleId: 'sale-1',
      onResumeReturn: (id) => resumed = id,
    );
    await tester.tap(find.byKey(const Key('cash-access-action')));
    expect(resumed, 'sale-1');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'search is a primary element and instructional copy is contextual',
    (tester) async {
      await pumpPos(tester, size: const Size(1440, 900), items: [coffee]);
      // The permanent explanatory paragraphs are gone from the workspace.
      expect(
        find.text(
          'The current cart is saved automatically. '
          'Save it for later to start another cart.',
        ),
        findsNothing,
      );
      expect(
        find.text('Ctrl + S to search · Enter to add by barcode'),
        findsNothing,
      );
      // The useful subtitle stays, and the shortcut hint lives in a tooltip.
      expect(
        find.text('Search or scan items to prepare a sale.'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Ctrl + S to search · Enter to add by barcode'),
        findsOneWidget,
      );
      // Saved-carts access sits in the header, above the search field.
      final search = find.byKey(const Key('catalog-search'));
      final savedButton = find.byKey(const Key('show-parked-drafts'));
      expect(search, findsOneWidget);
      expect(savedButton, findsOneWidget);
      expect(
        tester.getBottomLeft(savedButton).dy,
        lessThan(tester.getTopLeft(search).dy),
      );
      // Saving belongs to the active cart, not the catalog area.
      final save = find.byKey(const Key('park-active-draft'));
      expect(
        find.descendant(of: find.byType(DraftCartPanel), matching: save),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'save and clear are cart-contextual and the dialog never lingers',
    (tester) async {
      final drafts = await pumpPos(
        tester,
        size: const Size(1440, 900),
        items: [coffee],
      );
      final save = find.byKey(const Key('park-active-draft'));
      expect(tester.widget<IconButton>(save).onPressed, isNull);
      expect(find.byKey(const Key('clear-cart')), findsNothing);
      await tester.tap(find.byKey(const Key('add-coffee')));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(save).onPressed, isNotNull);
      expect(tester.widget<IconButton>(save).tooltip, 'Save cart for later');
      final clear = find.byKey(const Key('clear-cart'));
      expect(tester.widget<IconButton>(clear).tooltip, 'Clear cart');

      // Opening from the cart shows the transient form; the barrier dismisses it
      // cleanly and returns focus to search without leaving an overlay behind.
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('save-cart-panel')), findsOneWidget);
      expect(
        find.textContaining('products, quantities, prices and discounts'),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('save-cart-panel')), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('catalog-search')))
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      // Saving parks the cart, updates the header count and opens the list.
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('park-draft-title')),
        'Morning order',
      );
      await tester.tap(find.byKey(const Key('confirm-save-cart')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('save-cart-panel')), findsNothing);
      expect(find.byKey(const Key('saved-carts-panel')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SavedCartsButton),
          matching: find.text('Saved carts (1)'),
        ),
        findsOneWidget,
      );
      expect(drafts.records.values.single.cart.lines['coffee']?.name, 'Coffee');

      // Clearing stays a confirmed, destructive cart action.
      await tester.tap(find.byKey(const Key('close-saved-carts')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-coffee')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clear-cart')));
      await tester.pumpAndSettle();
      expect(
        find.text('All items will be removed from this draft.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Clear cart'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cart-item-count')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact window keeps saved carts and the sheet cart usable', (
    tester,
  ) async {
    await pumpPos(tester, size: const Size(460, 760), items: [coffee]);
    // Narrow header degrades to a badged icon button instead of clipping.
    expect(
      tester.widget(find.byKey(const Key('show-parked-drafts'))),
      isA<IconButton>(),
    );
    final openCart = find.byKey(const Key('open-cart-sheet'));
    expect(openCart, findsOneWidget);
    await tester.tap(find.byKey(const Key('add-coffee')));
    await tester.pumpAndSettle();
    await tester.tap(openCart);
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('park-active-draft'));
    expect(save, findsOneWidget);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-cart-panel')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('park-draft-title')),
      'Night order',
    );
    await tester.tap(find.byKey(const Key('confirm-save-cart')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-cart-panel')), findsNothing);
    // Dismissing the sheet reveals the saved list; nothing stays blocked.
    await tester.tapAt(const Offset(230, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-carts-panel')), findsOneWidget);
    expect(find.text('Night order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(1024, 700), const Size(700, 520)]) {
    testWidgets(
      'large text at $size keeps controls reachable without overflow',
      (tester) async {
        await pumpPos(tester, size: size, scale: 1.6, items: [coffee]);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('catalog-search')), findsOneWidget);
        expect(find.byKey(const Key('show-parked-drafts')), findsOneWidget);
        final addCoffee = find.byKey(const Key('add-coffee'));
        expect(addCoffee, findsOneWidget);
        // Large text can extend a card below a short catalog viewport.
        // Scroll as a user would, then verify the action can receive a tap.
        await tester.ensureVisible(addCoffee);
        await tester.pumpAndSettle();
        expect(addCoffee.hitTestable(), findsOneWidget);
        expect(tester.widget<IconButton>(addCoffee).onPressed, isNotNull);
        await tester.tap(addCoffee);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (find.byKey(const Key('open-cart-sheet')).evaluate().isNotEmpty) {
          await tester.tap(find.byKey(const Key('open-cart-sheet')));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<IconButton>(find.byKey(const Key('park-active-draft')))
                .onPressed,
            isNotNull,
          );
          await tester.tapAt(Offset(size.width / 2, 5));
          await tester.pumpAndSettle();
        } else {
          expect(
            tester
                .widget<IconButton>(find.byKey(const Key('park-active-draft')))
                .onPressed,
            isNotNull,
          );
        }
        // The saved-carts view still opens and closes at scaled text.
        await tester.tap(find.byKey(const Key('show-parked-drafts')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('saved-carts-panel')), findsOneWidget);
        await tester.tap(find.byKey(const Key('close-saved-carts')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('catalog-search')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
