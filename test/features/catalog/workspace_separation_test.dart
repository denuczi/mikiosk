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
import 'package:material_ui/material_ui.dart';

import '../../support/catalog_page_fixture.dart';
import '../../support/fake_draft_repository.dart';

void main() {
  for (final width in <double>[920, 1440]) {
    testWidgets(
      'separate POS and product management preserve the cart at $width px',
      (tester) async {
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
        final item = CatalogItem(
          stockSteps: 100,
          id: 'product-1',
          name: 'Rice without picture',
          price: Money(349, pack.currency),
          categoryId: null,
          barcode: '4006381333931',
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
        expect(find.byKey(const Key('manage-add-product')), findsNothing);
        expect(find.byKey(const Key('manage-add-category')), findsNothing);
        expect(find.byKey(const Key('add-product-1')), findsOneWidget);
        expect(find.text('Categories: All'), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('catalog-search')))
              .focusNode
              ?.hasFocus,
          isTrue,
        );
        await tester.tap(find.byKey(const Key('add-product-1')));
        await tester.pumpAndSettle();
        expect(find.text(r'$ 3.49'), findsWidgets);
        await tester.tap(find.byKey(const Key('nav-products')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('manage-add-product')), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('manage-search')))
              .focusNode
              ?.hasFocus,
          isTrue,
        );
        expect(find.byKey(const Key('manage-categories')), findsOneWidget);
        await tester.tap(find.byKey(const Key('manage-categories')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('category-add')), findsOneWidget);
        expect(find.byKey(const Key('manage-add-product')), findsNothing);
        await tester.tap(find.byKey(const Key('categories-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('manage-add-product')), findsOneWidget);
        expect(
          find.byKey(const Key('manage-product-product-1')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('add-product-1')), findsNothing);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Image &&
                widget.key != const Key('mikiosk-brand-image'),
          ),
          findsNothing,
        );
        await tester.tap(find.byKey(const Key('nav-pos')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('add-product-1')), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('catalog-search')))
              .focusNode
              ?.hasFocus,
          isTrue,
        );
        expect(find.byKey(const Key('checkout-open')), findsOneWidget);
        expect(find.text(r'$ 3.49'), findsWidgets);
        await tester.tap(find.byKey(const Key('nav-products')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('manage-search')), 'Rice');
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const Key('nav-pos')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('nav-products')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('manage-search')))
              .controller!
              .text,
          'Rice',
        );
        await tester.tap(find.byKey(const Key('nav-pos')));
        await tester.pumpAndSettle();
        if (width == 1440) {
          await tester.binding.setSurfaceSize(const Size(1120, 650));
          await tester.pumpAndSettle();
          final rail = find.byKey(const Key('workspace-rail-scrollbar'));
          final pos = find.byKey(const Key('nav-pos'));
          expect(rail, findsOneWidget);
          expect(pos.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(rail).right - tester.getRect(pos).right,
            greaterThanOrEqualTo(9),
          );
          final settings = find.byKey(const Key('nav-app-settings'));
          final brand = find.byKey(const Key('mikiosk-brand-image'));
          expect(settings.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(pos).width,
            closeTo(tester.getRect(settings).width, 0.1),
          );
          expect(
            tester.getCenter(pos).dx,
            closeTo(tester.getCenter(settings).dx, 0.1),
          );
          expect(
            tester.getCenter(pos).dx,
            closeTo(tester.getCenter(brand).dx, 0.1),
          );
          expect(tester.widget<Scrollbar>(rail).thumbVisibility, isFalse);
          await tester.binding.setSurfaceSize(const Size(1440, 650));
          await tester.pumpAndSettle();
          final posIcon = find.descendant(
            of: pos,
            matching: find.byIcon(Icons.point_of_sale_rounded),
          );
          final settingsIcon = find.descendant(
            of: settings,
            matching: find.byIcon(Icons.settings_outlined),
          );
          expect(
            tester.getCenter(posIcon).dx,
            closeTo(tester.getCenter(settingsIcon).dx, 0.1),
          );
          expect(
            tester.getCenter(posIcon).dx,
            closeTo(tester.getCenter(brand).dx, 1),
          );
          expect(find.byKey(const Key('mikiosk-brand-image')), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('inactive products remain manageable but cannot be sold', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(920, 900));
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
      id: 'inactive-1',
      name: 'Unavailable item',
      price: Money(249, pack.currency),
      categoryId: null,
      barcode: null,
      isActive: false,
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
            (ref) =>
                throw StateError('Unexpected SQLite access in widget test'),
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
    expect(find.byKey(const Key('add-inactive-1')), findsNothing);
    expect(
      find.text('No products are currently available for sale.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('nav-products')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('manage-product-inactive-1')), findsOneWidget);
    expect(find.text('Unavailable item'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('POS offers the products section when the catalog is empty', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(920, 900));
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
            (ref) =>
                throw StateError('Unexpected SQLite access in widget test'),
          ),
          storeConfigurationProvider.overrideWith((ref) async => store),
          promotionRulesProvider.overrideWith(
            (ref) => Stream.value(<PromotionRule>[]),
          ),

          taxRulesProvider.overrideWith((ref) => Stream.value(<TaxRule>[])),
          catalogPageProvider.overrideWith(
            (ref, query) => fixturePage(<CatalogItem>[], query),
          ),
          catalogStockLookupProvider.overrideWith(
            (ref) =>
                (id) => fixtureStockLookup(<CatalogItem>[], id),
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
    expect(find.text('Go to Products'), findsOneWidget);
    await tester.tap(find.text('Go to Products'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('manage-add-product')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
