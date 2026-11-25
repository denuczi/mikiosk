import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/kiosk_app.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';

import '../../support/catalog_page_fixture.dart';
import '../../support/fake_draft_repository.dart';

void main() {
  testWidgets('saving and resuming a cart never opens a blocking dialog', (
    tester,
  ) async {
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
    final item = CatalogItem(
      stockSteps: 100,
      id: 'coffee',
      name: 'Coffee',
      price: Money(350, pack.currency),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
    );
    final drafts = FakeDraftRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          countryPackProvider.overrideWithValue(pack),
          draftRepositoryProvider.overrideWith((ref) => drafts),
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
            (ref) => throw StateError(
              'Saved carts must not open SQLite in a widget test',
            ),
          ),
          storeConfigurationProvider.overrideWith((ref) async => store),
          promotionRulesProvider.overrideWith(
            (ref) => Stream.value(<PromotionRule>[]),
          ),
          taxRulesProvider.overrideWith((ref) => Stream.value(<TaxRule>[])),
          catalogPageProvider.overrideWith(
            (ref, query) => fixturePage([item], query),
          ),
          catalogStockLookupProvider.overrideWith(
            (ref) =>
                (id) => fixtureStockLookup([item], id),
          ),
          catalogCategoriesProvider.overrideWith(
            (ref) => Stream.value(<ProductCategory>[]),
          ),
          catalogCategoryCountsProvider.overrideWith(
            (ref) => Stream.value(<String, int>{}),
          ),
        ],
        child: const KioskApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-coffee')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('park-active-draft')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-cart-panel')), findsOneWidget);
    expect(
      find.textContaining('products, quantities, prices and discounts'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const Key('park-draft-title')),
      'Morning order',
    );
    await tester.tap(find.byKey(const Key('confirm-save-cart')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-cart-panel')), findsNothing);
    expect(find.byKey(const Key('saved-carts-panel')), findsOneWidget);
    expect(find.text('Morning order'), findsOneWidget);
    expect(find.byKey(const Key('catalog-search')), findsNothing);
    await tester.tap(find.byKey(const Key('close-saved-carts')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog-search')), findsOneWidget);
    await tester.tap(find.byKey(const Key('show-parked-drafts')));
    await tester.pumpAndSettle();
    expect(find.text('Morning order'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    final saved = drafts.records.values.single;
    expect(saved.cart.lines['coffee']?.name, 'Coffee');
    drafts.failWrites = true;
    await tester.tap(find.byKey(Key('resume-saved-cart-${saved.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-carts-panel')), findsOneWidget);
    drafts.failWrites = false;
    await tester.tap(find.byKey(Key('resume-saved-cart-${saved.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-carts-panel')), findsNothing);
    expect(drafts.records.values.single.cart.lines['coffee']?.name, 'Coffee');
    expect(tester.takeException(), isNull);
  });
}
