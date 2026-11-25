import '../../support/fake_draft_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/kiosk_app.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/sales/presentation/widgets/draft_cart_panel.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/catalog_page_fixture.dart';

void main() {
  testWidgets('configured global IVA reaches POS estimate and unit counter', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // The app follows the device locale; store.locale alone does not set it.
    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('es')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final pack = CountryPack.fromJson({
      'schemaVersion': 1,
      'id': 'generic',
      'version': 1,
      'locale': 'es',
      'currency': <String, Object?>{'code': 'USD', 'fractionDigits': 2},
      'receipt': <String, Object?>{'fiscalMode': 'non_fiscal'},
      'taxes': <Object?>[],
      'cashRoundingMinorUnits': 1,
    });
    final store = StoreConfiguration(
      id: '1db18e77-8142-42b7-b3d6-a00be0b2c2ef',
      businessName: 'La serena',
      countryPackId: 'generic',
      countryPackVersion: 1,
      currencyCode: 'USD',
      locale: 'es',
      deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
      createdAtUtcMs: 1795262400000,
      updatedAtUtcMs: 1795262400000,
      rowVersion: 1,
    );
    final product = CatalogItem(
      stockSteps: 100,
      id: 'milk',
      name: 'Leche',
      price: Money(100000, pack.currency),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
    );
    final iva = TaxRule(
      id: 'iva',
      name: 'IVA',
      scope: TaxScope.order,
      mode: TaxMode.added,
      rateBasisPoints: 2100,
      active: true,
      rowVersion: 1,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          countryPackProvider.overrideWithValue(pack),
          draftRepositoryProvider.overrideWith((ref) => FakeDraftRepository()),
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
            (ref) => throw StateError('Unexpected SQLite access in POS test'),
          ),
          storeConfigurationProvider.overrideWith((ref) async => store),
          promotionRulesProvider.overrideWith(
            (ref) => Stream.value(<PromotionRule>[]),
          ),
          taxRulesProvider.overrideWith((ref) => Stream.value([iva])),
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
    await tester.tap(find.byKey(const Key('add-milk')));
    await tester.pumpAndSettle();
    final panel = find.byType(DraftCartPanel);
    expect(panel, findsOneWidget);
    expect(Localizations.localeOf(tester.element(panel)).languageCode, 'es');
    expect(find.byKey(const Key('cart-item-count')), findsOneWidget);
    final scrollable = find
        .descendant(of: panel, matching: find.byType(Scrollable))
        .first;
    final total = find.byKey(const Key('cart-estimated-total-amount'));
    await tester.scrollUntilVisible(
      total,
      150,
      scrollable: scrollable,
      maxScrolls: 18,
    );
    await tester.pump();
    expect(tester.widget<Text>(total).data, r'$ 1.210,00');
    expect(
      tester.widget<Text>(find.byKey(const Key('cart-tax-line-iva'))).data,
      r'$ 210,00',
    );
    expect(find.text('IVA 21%'), findsOneWidget);
    expect(find.textContaining('Agregado al precio'), findsNothing);
    expect(find.textContaining('Incluido en el precio'), findsNothing);
    expect(find.byKey(const Key('checkout-open')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
