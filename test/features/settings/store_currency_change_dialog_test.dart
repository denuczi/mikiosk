import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/app/kiosk_app.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';
import 'package:mikiosk/features/sales/presentation/pos_workspace_screen.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/settings/domain/store_currency_change.dart';
import 'package:mikiosk/features/settings/presentation/store_currency_change_dialog.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../support/catalog_page_fixture.dart';
import '../../support/fake_draft_repository.dart';

final class _CurrencyRepository implements StoreCurrencyChangeRepository {
  _CurrencyRepository(this.current);
  CountryPack current;
  int applied = 0;
  Completer<void>? gate;
  CurrencyChangeException? failure;

  @override
  Future<CurrencyChangePreview> preview(
    CountryPack target,
    CurrencyConversionRate rate,
  ) async {
    if (failure case final error?) {
      throw error;
    }
    return CurrencyChangePreview(
      source: current.currency,
      target: target,
      rate: rate,
      products: 1,
      promotions: 0,
      customers: 0,
      samples: [
        (
          name: 'Coffee',
          before: Money(100, current.currency),
          after: rate.convert(Money(100, current.currency), target.currency),
          costBefore: null,
          costAfter: null,
        ),
      ],
      zeroAmounts: 0,
      revision: '$applied',
    );
  }

  @override
  Future<void> apply(CurrencyChangePreview expected) async {
    final pending = gate;
    if (pending != null) {
      await pending.future;
    }
    current = expected.target;
    applied++;
  }
}

void main() {
  final usd = CountryPack(
    id: 'generic',
    version: 1,
    locale: 'en',
    currency: Currency('USD', 2),
    cashRoundingMinorUnits: 1,
    fiscalMode: 'non_fiscal',
  );
  final packs = CountryPackCatalog(usd);
  final ars = packs.packs.firstWhere((p) => p.currency.code == 'ARS');
  const targetKey = Key('currency-target');
  const nominalKey = Key('currency-nominal');
  const reviewKey = Key('currency-review');
  const applyKey = Key('currency-apply');
  const confirmKey = Key('currency-confirm');

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> select(WidgetTester tester, String code) async {
    await tap(tester, find.byKey(targetKey));
    await tap(tester, find.textContaining('$code ·').last);
  }

  Future<void> review(WidgetTester tester, String code) async {
    await select(tester, code);
    await tap(tester, find.byKey(nominalKey));
    await tap(tester, find.byKey(reviewKey));
  }

  testWidgets(
    'currency dialog validates, cancels, and locks actions while applying at narrow width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _CurrencyRepository(usd);
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.25)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => StoreCurrencyChangeDialog(
                    current: usd,
                    packs: [usd, ars],
                    repository: repository,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tap(tester, find.text('Open'));
      await select(tester, 'ARS');
      await tap(tester, find.byKey(reviewKey));
      expect(find.byKey(applyKey), findsNothing);
      expect(find.textContaining('positive decimal rate'), findsOneWidget);
      await tap(tester, find.byKey(nominalKey));
      await tap(tester, find.byKey(reviewKey));
      expect(
        tester.widget<FilledButton>(find.byKey(applyKey)).onPressed,
        isNull,
      );
      await tap(tester, find.byKey(confirmKey));
      await tap(tester, find.text('Cancel'));
      expect(repository.applied, 0);
      await tap(tester, find.text('Open'));
      repository.failure = const CurrencyChangeException(
        CurrencyChangeFailure.zeroPrice,
        recordName: 'Coffee',
      );
      await review(tester, 'ARS');
      expect(find.byKey(applyKey), findsNothing);
      expect(find.textContaining('Coffee'), findsOneWidget);
      repository.failure = null;
      await tap(tester, find.byKey(reviewKey));
      await tap(tester, find.byKey(confirmKey));
      repository.gate = Completer<void>();
      await tap(tester, find.byKey(applyKey));
      expect(
        tester.widget<FilledButton>(find.byKey(applyKey)).onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(StoreCurrencyChangeDialog), findsOneWidget);
      repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(repository.applied, 1);
      expect(find.byType(StoreCurrencyChangeDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'settings refreshes monetary providers and remounts POS after repeated currency changes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      PackageInfo.setMockInitialValues(
        appName: 'Mikiosk',
        packageName: 'mikiosk',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
        installerStore: null,
      );
      final repository = _CurrencyRepository(usd);
      final drafts = FakeDraftRepository();
      final container = ProviderContainer(
        overrides: [
          countryPackCatalogProvider.overrideWithValue(packs),
          storeConfigurationProvider.overrideWith(
            (ref) async => StoreConfiguration(
              id: 'store',
              businessName: 'Coffee shop',
              countryPackId: repository.current.id,
              countryPackVersion: repository.current.version,
              currencyCode: repository.current.currency.code,
              locale: repository.current.locale,
              deviceId: 'device',
              createdAtUtcMs: 1000,
              updatedAtUtcMs: 1000,
              rowVersion: repository.applied + 1,
              currencyEpoch: repository.applied,
            ),
          ),
          storeCurrencyChangeRepositoryProvider.overrideWithValue(repository),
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
            (ref) => throw StateError('Unexpected database access'),
          ),
          draftRepositoryProvider.overrideWithValue(drafts),
          promotionRulesProvider.overrideWith(
            (ref) => Stream.value(<PromotionRule>[]),
          ),
          taxRulesProvider.overrideWith((ref) => Stream.value(<TaxRule>[])),
          catalogPageProvider.overrideWith(
            (ref, query) => fixturePage([
              CatalogItem(
                id: 'coffee',
                name: 'Coffee',
                price: Money(100, ref.watch(countryPackProvider).currency),
                categoryId: null,
                barcode: null,
                isActive: true,
                rowVersion: 1,
                stockSteps: 5,
              ),
            ], query),
          ),
          catalogCategoriesProvider.overrideWith(
            (ref) => Stream.value(<ProductCategory>[]),
          ),
          catalogStockLookupProvider.overrideWith(
            (ref) =>
                (id) async => null,
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const KioskApp(),
        ),
      );
      await tester.pumpAndSettle();
      var pos = tester.state(find.byType(PosWorkspaceScreen));
      for (final code in ['ARS', 'USD']) {
        await tap(tester, find.byKey(const Key('nav-app-settings')));
        await tap(tester, find.byKey(const Key('open-currency-change')));
        await review(tester, code);
        await tap(tester, find.byKey(confirmKey));
        await tap(tester, find.byKey(applyKey));
        expect(container.read(countryPackProvider).currency.code, code);
        final next = tester.state(find.byType(PosWorkspaceScreen));
        expect(next, isNot(same(pos)));
        pos = next;
        expect(
          tester
              .widget<PosWorkspaceScreen>(find.byType(PosWorkspaceScreen))
              .store
              .businessName,
          'Coffee shop',
        );
        expect(find.byKey(const Key('add-coffee')), findsOneWidget);
        expect(drafts.records, isEmpty);
        expect(tester.takeException(), isNull);
      }
      expect(repository.applied, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
