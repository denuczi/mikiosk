import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/presentation/money_display.dart';
import '../core/domain/app_preferences.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';
import 'design/pos_theme.dart';
import 'providers.dart';

/// Application preferences are independent from the active store profile.
final class KioskApp extends ConsumerWidget {
  const KioskApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(appPreferencesControllerProvider);
    return ValueListenableBuilder<AppPreferences>(
      valueListenable: controller,
      builder: (context, preferences, child) => MaterialApp.router(
        title: 'Mikiosk',
        debugShowCheckedModeBanner: false,
        theme: PosPalette.light(),
        darkTheme: PosPalette.dark(),
        themeMode: switch (preferences.theme) {
          AppThemePreference.system => ThemeMode.system,
          AppThemePreference.light => ThemeMode.light,
          AppThemePreference.dark => ThemeMode.dark,
        },
        locale: switch (preferences.language) {
          AppLanguagePreference.system => null,
          AppLanguagePreference.es => const Locale('es'),
          AppLanguagePreference.en => const Locale('en'),
          AppLanguagePreference.pt => const Locale('pt'),
        },
        routerConfig: appRouter,
        builder: (context, child) => MoneyDisplayScope(
          preferences: preferences,
          child: child ?? const SizedBox.shrink(),
        ),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  }
}
