import '../../support/fake_draft_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/kiosk_app.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/catalog_page_fixture.dart';

void main() {
  // The docked cart has 289 logical pixels of content width at these sizes.
  // Long totals must wrap instead of disappearing beyond its right edge.
  for (final width in [920.0, 1440.0]) {
    testWidgets('cart amounts stay readable at ${width.toInt()} px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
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
        name: 'Product without a photo',
        price: Money(1234567890123, pack.currency),
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            countryPackProvider.overrideWithValue(pack),
            draftRepositoryProvider.overrideWith(
              (ref) => FakeDraftRepository(),
            ),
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
                  (id) => fixtureStockLookup([product], id),
            ),
            catalogCategoriesProvider.overrideWith(
              (ref) => Stream.value(<ProductCategory>[]),
            ),
          ],
          child: const KioskApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-product-1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(r'$ 12,345,678,901.23'), findsWidgets);

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The total lives in a lazily built sliver; scroll the cart, not
      // the separate product-grid Scrollable.
      final cartScrollable = find
          .descendant(
            of: find.byType(DraftCartPanel),
            matching: find.byType(Scrollable),
          )
          .first;
      final totalFinder = find.byKey(const Key('cart-estimated-total-amount'));
      await tester.scrollUntilVisible(
        totalFinder,
        160,
        scrollable: cartScrollable,
        maxScrolls: 15,
      );
      await tester.pump();
      expect(tester.widget<Text>(totalFinder).data, r'$ 24,691,357,802.46');
      expect(find.byKey(const Key('checkout-open')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
