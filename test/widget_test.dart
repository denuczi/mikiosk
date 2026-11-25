import 'support/fake_draft_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/kiosk_app.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/presentation/pos_sound.dart';
import 'package:mikiosk/features/app_settings/presentation/app_preferences_controller.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:material_ui/material_ui.dart';

import 'support/catalog_page_fixture.dart';

void main() {
  testWidgets(
    'catalog renders without product images and enables checkout for a draft',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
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
      final product = CatalogItem(
        stockSteps: 100,
        id: 'product-1',
        name: 'Rice without photo',
        price: Money(349, pack.currency),
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
      );
      final drafts = FakeDraftRepository();
      final preferences = AppPreferencesController();
      addTearDown(preferences.dispose);
      var soundRequests = 0;
      var hasStock = true;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(PosSound.channel, (call) async {
        expect(call.method, 'play');
        // Feedback must follow a successful durable draft write.
        expect(drafts.records.values.single.cart.lines[product.id], isNotNull);
        soundRequests++;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(PosSound.channel, null),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            countryPackProvider.overrideWithValue(pack),
            draftRepositoryProvider.overrideWith((ref) => drafts),
            appPreferencesControllerProvider.overrideWithValue(preferences),
            cashAccessProvider.overrideWith((ref) async {
              final currency = ref.watch(countryPackProvider).currency;
              return (
                baseCurrency: currency,
                openCurrency: currency,
                sessionOpenedAt: null,
                availableMinor: 100000,
                pendingReturnSaleId: null,
                pendingCheckout: false,
              );
            }),
            appDatabaseProvider.overrideWith(
              (ref) =>
                  throw StateError('Unexpected SQLite access in widget test'),
            ),
            storeConfigurationProvider.overrideWith((ref) async => store),
            promotionRulesProvider.overrideWith(
              (ref) => Stream.value(<PromotionRule>[]),
            ),

            taxRulesProvider.overrideWith((ref) => Stream.value(<TaxRule>[])),
            catalogPageProvider.overrideWith(
              (ref, query) => fixturePage([product], query),
            ),
            catalogStockLookupProvider.overrideWith(
              (ref) =>
                  (id) => hasStock
                  ? fixtureStockLookup([product], id)
                  : Future<CatalogItem?>.value(),
            ),
            catalogCategoriesProvider.overrideWith(
              (ref) => Stream.value(<ProductCategory>[]),
            ),
          ],
          child: const KioskApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Corner shop'), findsWidgets);
      expect(find.text('Rice without photo'), findsOneWidget);
      expect(soundRequests, 0);
      // An empty cart intentionally does not render the checkout summary.
      expect(find.byKey(const Key('checkout-open')), findsNothing);
      await tester.tap(find.byKey(const Key('add-product-1')));
      await tester.pumpAndSettle();
      expect(find.text('Rice without photo'), findsNWidgets(2));
      expect(soundRequests, 1);
      expect(find.text(r'$ 3.49'), findsWidgets);
      // Checkout is available only for a populated and valid draft.
      final cartScrollable = find
          .descendant(
            of: find.byType(DraftCartPanel),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('cart-estimated-total-amount')),
        160,
        scrollable: cartScrollable,
        maxScrolls: 15,
      );
      await tester.pump();
      final checkoutText = find.descendant(
        of: find.byKey(const Key('checkout-open')),
        matching: find.text('Checkout'),
      );
      expect(checkoutText, findsOneWidget);
      final checkoutButton = find
          .ancestor(of: checkoutText, matching: find.byType(FilledButton))
          .first;
      expect(tester.widget<FilledButton>(checkoutButton).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image && widget.key != const Key('mikiosk-brand-image'),
        ),
        findsNothing,
      );

      drafts.failWrites = true;
      await tester.tap(find.byKey(const Key('add-product-1')));
      await tester.pumpAndSettle();
      expect(soundRequests, 1);
      expect(drafts.records.values.single.cart.unitCount, 1);

      drafts.failWrites = false;
      hasStock = false;
      await tester.tap(find.byKey(const Key('add-product-1')));
      await tester.pumpAndSettle();
      expect(soundRequests, 1);
      expect(drafts.records.values.single.cart.unitCount, 1);

      hasStock = true;
      await preferences.update((p) => p.copyWith(posSoundEnabled: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-product-1')));
      await tester.pumpAndSettle();
      expect(soundRequests, 1);
      expect(drafts.records.values.single.cart.unitCount, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
