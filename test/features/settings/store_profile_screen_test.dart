import 'dart:convert';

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
import 'package:mikiosk/features/sales/presentation/pos_workspace_screen.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/settings/domain/store_profile.dart';
import 'package:mikiosk/features/settings/presentation/store_profile_screen.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../support/catalog_page_fixture.dart';
import '../../support/fake_draft_repository.dart';

final class _ProfileRepository implements StoreProfileRepository {
  StoreBusinessProfile profile = StoreBusinessProfile(
    storeId: '59f819be-b15b-4717-b4b3-a09af110feba',
    rowVersion: 1,
    currencyCode: 'USD',
    details: StoreProfileInput({
      StoreProfileField.businessName: 'Original shop',
    }),
  );
  bool failWrites = false;
  bool conflict = false;
  int writes = 0;

  @override
  Future<StoreBusinessProfile> load() async => profile;

  @override
  Future<StoreBusinessProfile> save(
    StoreBusinessProfile original,
    StoreProfileInput input,
  ) async {
    if (conflict) throw const StoreProfileConflict();
    if (failWrites) throw StateError('Simulated write failure');
    writes++;
    profile = StoreBusinessProfile(
      storeId: original.storeId,
      rowVersion: original.rowVersion + 1,
      currencyCode: original.currencyCode,
      details: input,
    );
    return profile;
  }
}

void main() {
  const saveKey = Key('store-profile-save');
  const nameKey = Key('store-profile-businessName');
  const emailKey = Key('store-profile-email');
  const backKey = Key('store-profile-back');

  Widget app(
    _ProfileRepository repository, {
    bool dark = false,
    double scale = 1,
    String locale = 'en',
    StoreLogoPicker? pickLogo,
  }) => MaterialApp(
    theme: dark ? PosPalette.dark() : PosPalette.light(),
    locale: Locale(locale),
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          key: const Key('open-test-profile'),
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => StoreProfileScreen(
                repository: repository,
                pickLogo: pickLogo ?? () async => null,
                onSaved: () {},
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  );

  Future<void> open(
    WidgetTester tester,
    _ProfileRepository repository, {
    bool dark = false,
    double scale = 1,
    String locale = 'en',
    StoreLogoPicker? pickLogo,
  }) async {
    await tester.pumpWidget(
      app(
        repository,
        dark: dark,
        scale: scale,
        locale: locale,
        pickLogo: pickLogo,
      ),
    );
    await tester.tap(find.byKey(const Key('open-test-profile')));
    await tester.pumpAndSettle();
  }

  Future<void> edit(WidgetTester tester, Key key, String value) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.enterText(finder, value);
    await tester.pumpAndSettle();
  }

  testWidgets('profile form reflows in both themes and at large text scale', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final (size, scale, locale, dark) in [
      (const Size(1280, 800), 1.0, 'en', false),
      (const Size(700, 520), 1.6, 'es', true),
      (const Size(600, 520), 1.0, 'pt', false),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await open(
        tester,
        _ProfileRepository(),
        dark: dark,
        scale: scale,
        locale: locale,
      );
      expect(find.byKey(nameKey), findsOneWidget);
      final footer = find.byKey(const Key('store-profile-receiptFooter'));
      await tester.ensureVisible(footer);
      await tester.pumpAndSettle();
      expect(footer.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(find.byKey(saveKey)).bottom,
        lessThanOrEqualTo(size.height),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(backKey));
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'invalid input and failed saves preserve the draft; valid save persists it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _ProfileRepository();
      await open(tester, repository);
      await edit(tester, nameKey, 'Updated shop');
      await edit(tester, emailKey, 'wrong');
      await tester.tap(find.byKey(saveKey));
      await tester.pumpAndSettle();
      expect(repository.writes, 0);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await edit(tester, emailKey, 'contact@example.com');
      repository.failWrites = true;
      await tester.tap(find.byKey(saveKey));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Could not save store information. Your changes are still here. Try again.',
        ),
        findsOneWidget,
      );
      expect(repository.writes, 0);
      repository.failWrites = false;
      await tester.tap(find.byKey(saveKey));
      await tester.pumpAndSettle();
      expect(repository.writes, 1);
      expect(
        repository.profile.details[StoreProfileField.businessName],
        'Updated shop',
      );
      expect(
        repository.profile.details[StoreProfileField.email],
        'contact@example.com',
      );
      expect(
        tester.widget<FilledButton>(find.byKey(saveKey)).onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'leaving a dirty profile requires explicit discard confirmation',
    (tester) async {
      final repository = _ProfileRepository();
      await open(tester, repository);
      await edit(tester, nameKey, 'Unsaved shop');
      await tester.tap(find.byKey(backKey));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(nameKey), findsOneWidget);
      expect(repository.writes, 0);
      await tester.tap(find.byKey(backKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard changes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('open-test-profile')), findsOneWidget);
      expect(
        repository.profile.details[StoreProfileField.businessName],
        'Original shop',
      );
    },
  );

  testWidgets('conflicting edits are not retried or silently overwritten', (
    tester,
  ) async {
    final repository = _ProfileRepository()..conflict = true;
    await open(tester, repository);
    await edit(tester, nameKey, 'Stale edit');
    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();
    expect(repository.writes, 0);
    expect(tester.widget<FilledButton>(find.byKey(saveKey)).onPressed, isNull);
    expect(
      find.text(
        'The store was updated elsewhere. Close and reopen this page to load the latest data.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'logo selection, cancellation and removal are explicit profile edits',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _ProfileRepository();
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAFElEQVR4nGOUdEz5z8DAwMDEAAUAGb0Bwbgdq34AAAAASUVORK5CYII=',
      );
      var selections = 0;
      await open(
        tester,
        repository,
        pickLogo: () async {
          selections++;
          return selections == 1 ? null : png;
        },
      );
      final pick = find.byKey(const Key('store-profile-logo-pick'));
      await tester.tap(pick);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byKey(saveKey)).onPressed,
        isNull,
      );
      await tester.tap(pick);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(saveKey));
      await tester.pumpAndSettle();
      expect(repository.profile.details.logo, orderedEquals(png));
      expect(find.text('Store information saved.'), findsOneWidget);
      await tester.tap(find.text('Remove image'));
      await tester.pumpAndSettle();
      expect(find.byKey(saveKey).hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(saveKey));
      await tester.pumpAndSettle();
      expect(repository.profile.details.logo, isNull);
      expect(repository.writes, 2);
    },
  );

  testWidgets(
    'Settings opens the profile and refreshing the store name preserves the POS cart',
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'Mikiosk',
        packageName: 'mikiosk',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
        installerStore: null,
      );
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final profileRepository = _ProfileRepository();
      final drafts = FakeDraftRepository();
      final pack = CountryPack(
        id: 'generic',
        version: 1,
        locale: 'en',
        currency: Currency('USD', 2),
        cashRoundingMinorUnits: 1,
        fiscalMode: 'non_fiscal',
      );
      final item = CatalogItem(
        id: 'rice',
        name: 'Rice',
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
        stockSteps: 10,
        price: Money(349, pack.currency),
      );
      var reads = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            countryPackProvider.overrideWithValue(pack),
            storeProfileRepositoryProvider.overrideWithValue(profileRepository),
            storeLogoPickerProvider.overrideWithValue(() async => null),
            storeConfigurationProvider.overrideWith((ref) async {
              reads++;
              final profile = profileRepository.profile;
              return StoreConfiguration(
                id: profile.storeId,
                businessName: profile.details[StoreProfileField.businessName],
                countryPackId: 'generic',
                countryPackVersion: 1,
                currencyCode: 'USD',
                locale: 'en',
                deviceId: 'device',
                createdAtUtcMs: 1000,
                updatedAtUtcMs: 1000,
                rowVersion: profile.rowVersion,
              );
            }),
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
              (ref) => throw StateError('Unexpected SQLite access'),
            ),
            draftRepositoryProvider.overrideWithValue(drafts),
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
          ],
          child: const KioskApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Original shop'), findsOneWidget);
      final posState = tester.state(find.byType(PosWorkspaceScreen));
      await tester.tap(find.byKey(const Key('add-rice')));
      await tester.pumpAndSettle();
      final draft = drafts.records.values.single;
      expect(draft.cart.isEmpty, isFalse);
      await tester.tap(find.byKey(const Key('nav-app-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-store-profile')));
      await tester.pumpAndSettle();
      await edit(tester, nameKey, 'Renamed shop');
      await tester.tap(find.byKey(saveKey));
      await tester.pumpAndSettle();
      expect(profileRepository.writes, 1);
      expect(
        profileRepository.profile.details[StoreProfileField.businessName],
        'Renamed shop',
      );
      await tester.tap(find.byKey(backKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-pos')));
      await tester.pumpAndSettle();
      // Riverpod can defer an invalidated provider while its route is covered.
      expect(reads, 2);
      expect(find.text('Renamed shop'), findsOneWidget);
      expect(tester.state(find.byType(PosWorkspaceScreen)), same(posState));
      expect(drafts.records.values.single.id, draft.id);
      expect(
        drafts.records.values.single.cart.lines['rice']!.quantity,
        draft.cart.lines['rice']!.quantity,
      );
      expect(
        drafts.records.values.single.cart.total.minorUnits,
        draft.cart.total.minorUnits,
      );
      expect(drafts.records.values.single.cart.isEmpty, isFalse);
      expect(find.byKey(const Key('checkout-open')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
