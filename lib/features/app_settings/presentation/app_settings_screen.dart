import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/providers.dart';
import '../../../core/presentation/money_display.dart';
import '../../../core/domain/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/domain/app_preferences.dart';

/// Per-device application preferences. This screen never edits store data.
final class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

final class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();
  bool _saving = false;

  Future<void> _change(AppPreferences Function(AppPreferences) change) async {
    if (_saving) return;
    final message = AppLocalizations.of(context)!.appSettingsSaveFailure;
    setState(() => _saving = true);
    try {
      await ref.read(appPreferencesControllerProvider).update(change);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reset() async {
    if (_saving) return;
    final message = AppLocalizations.of(context)!.appSettingsSaveFailure;
    setState(() => _saving = true);
    try {
      await ref
          .read(appPreferencesControllerProvider)
          .resetCorruptPreferences();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = ref.watch(appPreferencesControllerProvider);
    final currency = ref.watch(countryPackProvider).currency;
    return ValueListenableBuilder<AppPreferences>(
      valueListenable: controller,
      builder: (context, preferences, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final glow = isDark && !preferences.reduceEffects;
        final money = MoneyDisplay.of(context);
        final example = money.format(Money(123456789, currency));
        return DecoratedBox(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            gradient: glow
                ? const RadialGradient(
                    center: Alignment(0.8, -0.9),
                    radius: 1.35,
                    colors: [Color(0xFF20372B), Color(0xFF101713)],
                  )
                : null,
          ),
          child: ListView(
            key: const Key('application-settings-scroll'),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
            children: [
              Text(
                l10n.appSettingsTitle,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.appSettingsDescription,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 22),
              if (controller.readFailure) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.appSettingsCorruptWarning),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _saving ? null : _reset,
                          child: Text(l10n.appSettingsReset),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _SettingsSection(
                title: l10n.appSettingsAppearance,
                icon: Icons.palette_outlined,
                children: [
                  _PreferenceSelector<AppThemePreference>(
                    label: l10n.appSettingsTheme,
                    current: preferences.theme,
                    options: [
                      (AppThemePreference.system, l10n.appSettingsSystem),
                      (AppThemePreference.light, l10n.appSettingsLight),
                      (AppThemePreference.dark, l10n.appSettingsDark),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => _change((p) => p.copyWith(theme: value)),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.appSettingsReduceEffects),
                    subtitle: Text(l10n.appSettingsReduceEffectsHint),
                    value: preferences.reduceEffects,
                    onChanged: _saving
                        ? null
                        : (value) =>
                              _change((p) => p.copyWith(reduceEffects: value)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SettingsSection(
                title: l10n.appSettingsLanguage,
                icon: Icons.language_outlined,
                children: [
                  _PreferenceSelector<AppLanguagePreference>(
                    label: l10n.appSettingsLanguage,
                    current: preferences.language,
                    options: [
                      (AppLanguagePreference.system, l10n.appSettingsSystem),
                      (AppLanguagePreference.es, 'Español'),
                      (AppLanguagePreference.en, 'English'),
                      (AppLanguagePreference.pt, 'Português'),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) =>
                              _change((p) => p.copyWith(language: value)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SettingsSection(
                title: l10n.appSettingsMoney,
                icon: Icons.payments_outlined,
                children: [
                  Text(
                    l10n.appSettingsMoneyHint,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${l10n.moneyCurrency}: ${currency.code}',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    l10n.storeCurrencyNotice,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  _PreferenceSelector<AppNumberPreference>(
                    label: l10n.appSettingsNumberFormat,
                    current: preferences.numbers,
                    options: [
                      (
                        AppNumberPreference.followLanguage,
                        l10n.appSettingsFollowLanguage,
                      ),
                      (AppNumberPreference.decimalComma, '1.234,56'),
                      (AppNumberPreference.decimalPoint, '1,234.56'),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => _change((p) => p.copyWith(numbers: value)),
                  ),
                  const SizedBox(height: 10),
                  _PreferenceSelector<AppCurrencySymbolPreference>(
                    label: l10n.appSettingsSymbol,
                    current: preferences.currencySymbol,
                    options: [
                      (
                        AppCurrencySymbolPreference.compact,
                        l10n.appSettingsCompactSymbol,
                      ),
                      (
                        AppCurrencySymbolPreference.distinctive,
                        l10n.appSettingsDistinctiveSymbol,
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) =>
                              _change((p) => p.copyWith(currencySymbol: value)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.appSettingsMoneyExample(example),
                    key: const Key('app-money-example'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SettingsSection(
                title: l10n.appSettingsAbout,
                icon: Icons.info_outline,
                children: [
                  const Text(
                    'Mikiosk',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
                  ),
                  const SizedBox(height: 5),
                  const Text('Ignacio Sanguina · 2026'),
                  const SizedBox(height: 8),
                  FutureBuilder<PackageInfo>(
                    future: _packageInfo,
                    builder: (context, snapshot) => Text(
                      '${l10n.appSettingsVersion}: ${snapshot.hasData ? snapshot.data!.version : '—'}',
                      key: const Key('app-version'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 780),
    child: Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 21),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    ),
  );
}

final class _PreferenceSelector<T extends Enum> extends StatelessWidget {
  const _PreferenceSelector({
    required this.label,
    required this.current,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T current;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        isExpanded: true,
        value: current,
        items: [
          for (final item in options)
            DropdownMenuItem<T>(value: item.$1, child: Text(item.$2)),
        ],
        onChanged: onChanged == null
            ? null
            : (value) {
                if (value != null) onChanged!(value);
              },
      ),
    ),
  );
}
