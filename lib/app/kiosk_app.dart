import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/presentation/money_display.dart';
import '../core/domain/app_preferences.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';
import 'design/pos_theme.dart';
import 'providers.dart';

/// Application preferences are independent from the active store profile.
final class KioskApp extends ConsumerStatefulWidget {
  const KioskApp({this.home, this.transitioning = false, super.key});

  final Widget? home;
  final bool transitioning;

  @override
  ConsumerState<KioskApp> createState() => _KioskAppState();
}

final class _KioskAppState extends ConsumerState<KioskApp> {
  late final _router = createAppRouter(home: widget.home);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        routerConfig: _router,
        builder: (context, child) => MoneyDisplayScope(
          preferences: preferences,
          child: Stack(
            fit: StackFit.expand,
            children: [
              child ?? const SizedBox.shrink(),
              if (widget.transitioning)
                ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: AppLocalizations.of(context)!.accessBusy,
                    ),
                  ),
                ),
            ],
          ),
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
