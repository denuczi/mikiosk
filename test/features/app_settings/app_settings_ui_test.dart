import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/kiosk_app.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/features/app_settings/presentation/app_settings_screen.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/presentation/money_display.dart';
import 'package:mikiosk/core/domain/app_preferences.dart';
import 'package:mikiosk/features/app_settings/presentation/app_preferences_controller.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'switching UI language and theme does not reload or edit the store',
    (tester) async {
      final controller = AppPreferencesController(
        initial: const AppPreferences(language: AppLanguagePreference.en),
      );
      addTearDown(controller.dispose);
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
      var storeReads = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesControllerProvider.overrideWithValue(controller),
            countryPackProvider.overrideWithValue(pack),
            countryPackCatalogProvider.overrideWithValue(
              CountryPackCatalog(pack),
            ),
            storeConfigurationProvider.overrideWith((ref) async {
              storeReads++;
              return null;
            }),
          ],
          child: const KioskApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Create your local store'), findsOneWidget);
      expect(storeReads, 1);
      await controller.update(
        (p) => p.copyWith(
          language: AppLanguagePreference.es,
          theme: AppThemePreference.dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Crea tu comercio'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('Crea tu comercio'))).brightness,
        Brightness.dark,
      );
      expect(storeReads, 1);
    },
  );

  testWidgets('settings reflow at desktop and narrow widths in both themes', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Mikiosk',
      packageName: 'mikiosk',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
      installerStore: null,
    );
    final controller = AppPreferencesController(
      initial: const AppPreferences(),
    );
    addTearDown(controller.dispose);
    final pack = CountryPack(
      id: 'generic',
      version: 1,
      locale: 'en',
      currency: Currency('USD', 2),
      cashRoundingMinorUnits: 1,
      fiscalMode: 'non_fiscal',
    );
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final size in [const Size(1280, 800), const Size(600, 520)]) {
      tester.view.physicalSize = size;
      for (final theme in [PosPalette.light(), PosPalette.dark()]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appPreferencesControllerProvider.overrideWithValue(controller),
              countryPackProvider.overrideWithValue(pack),
              countryPackCatalogProvider.overrideWithValue(
                CountryPackCatalog(pack),
              ),
            ],
            child: MaterialApp(
              theme: theme,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: AppSettingsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('app-money-example')), findsOneWidget);
        expect(find.byKey(const Key('app-contact-email')), findsOneWidget);
        expect(find.byKey(const Key('mikiosk-brand-image')), findsOneWidget);
        expect(find.byIcon(Icons.shopping_basket_outlined), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
    final soundSwitch = find.byKey(const Key('pos-sound-enabled'));
    await tester.ensureVisible(soundSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(soundSwitch).value, isTrue);
    await tester.tap(soundSwitch);
    await tester.pumpAndSettle();
    expect(controller.value.posSoundEnabled, isFalse);
    expect(tester.widget<SwitchListTile>(soundSwitch).value, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('money presentation changes without changing minor units', (
    tester,
  ) async {
    const settings = AppPreferences(
      numbers: AppNumberPreference.decimalComma,
      currencySymbol: AppCurrencySymbolPreference.distinctive,
    );
    final value = Money(123456789, Currency('USD', 2));
    late String formatted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoneyDisplayScope(
            preferences: settings,
            child: Builder(
              builder: (context) {
                formatted = MoneyDisplay.of(context).format(value);
                return Text(formatted);
              },
            ),
          ),
        ),
      ),
    );
    expect(formatted, r'US$ 1.234.567,89');
    expect(value.minorUnits, 123456789);
  });
}
