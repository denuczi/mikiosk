import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../access/domain/access_policy.dart';
import '../../../app/providers.dart';
import '../../../app/documents/receipt_settings_dialog.dart';
import '../../../app/widgets/mikiosk_brand.dart';
import '../../../app/widgets/storage_maintenance.dart';
import '../../../core/data/app_storage.dart';
import '../../../core/presentation/money_display.dart';
import '../../../core/presentation/currency_name.dart';
import '../../../core/domain/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/domain/app_preferences.dart';

/// Per-device application preferences. This screen never edits store data.
final class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({
    this.onOpenStoreProfile,
    this.onOpenCurrencyChange,
    this.onOpenAccess,
    this.onOpenActivity,
    this.protectionEnabled = false,
    super.key,
  });

  final VoidCallback? onOpenStoreProfile;
  final VoidCallback? onOpenCurrencyChange;
  final VoidCallback? onOpenAccess;
  final VoidCallback? onOpenActivity;
  final bool protectionEnabled;

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

final class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();
  bool _saving = false;

  Future<void> _change(AppPreferences Function(AppPreferences) change) async {
    if (_saving ||
        !ref
            .read(commercialAccessProvider)
            .allows(AccessAction.manageStoreSettings)) {
      return;
    }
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
    if (_saving ||
        !ref
            .read(commercialAccessProvider)
            .allows(AccessAction.manageStoreSettings)) {
      return;
    }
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
        final money = MoneyDisplay.of(context);
        final example = money.format(Money(123456789, currency));
        final appearance = _SettingsSection(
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
            const Divider(height: 24),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.appSettingsReduceEffects),
              subtitle: Text(l10n.appSettingsReduceEffectsHint),
              value: preferences.reduceEffects,
              onChanged: _saving
                  ? null
                  : (value) => _change((p) => p.copyWith(reduceEffects: value)),
            ),
          ],
        );
        final pointOfSale = _SettingsSection(
          title: l10n.appSettingsPos,
          icon: Icons.point_of_sale_rounded,
          children: [
            SwitchListTile.adaptive(
              key: const Key('pos-sound-enabled'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.appSettingsPosSound),
              subtitle: Text(l10n.appSettingsPosSoundHint),
              value: preferences.posSoundEnabled,
              onChanged: _saving || controller.readFailure
                  ? null
                  : (value) =>
                        _change((p) => p.copyWith(posSoundEnabled: value)),
            ),
            const Divider(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.print_outlined),
              title: Text(l10n.receiptSettings),
              subtitle: Text(
                receiptPaperLabel(preferences.receipts.paper, l10n),
              ),
              trailing: const Icon(Icons.chevron_right),
              enabled: !_saving && !controller.readFailure,
              onTap: _saving || controller.readFailure
                  ? null
                  : () => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) =>
                          ReceiptSettingsDialog(initial: preferences.receipts),
                    ),
            ),
          ],
        );
        final language = _SettingsSection(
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
                  : (value) => _change((p) => p.copyWith(language: value)),
            ),
          ],
        );
        final regional = _SettingsSection(
          title: l10n.appSettingsMoney,
          icon: Icons.payments_outlined,
          children: [
            Text(l10n.moneyCurrency, style: theme.textTheme.labelLarge),
            const SizedBox(height: 5),
            Text(
              '${currencyName(l10n, currency.code)} · ${currency.code}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(l10n.storeCurrencyNotice, style: theme.textTheme.bodySmall),
            if (widget.onOpenCurrencyChange != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('open-currency-change'),
                onPressed: _saving ? null : widget.onOpenCurrencyChange,
                icon: const Icon(Icons.currency_exchange),
                label: Text(l10n.currencyChangeTitle),
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _showCurrencies,
                icon: const Icon(Icons.language_outlined, size: 18),
                label: Text(l10n.appSettingsSupportedCurrencies),
              ),
            ),
            const Divider(height: 24),
            Text(l10n.appSettingsMoneyHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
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
            const SizedBox(height: 12),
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
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    l10n.appSettingsPreview,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    example,
                    key: const Key('app-money-example'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        final about = _SettingsSection(
          title: l10n.appSettingsAbout,
          icon: Icons.info_outline,
          children: [
            Row(
              children: [
                const MikioskBrand(size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mikiosk',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      FutureBuilder<PackageInfo>(
                        future: _packageInfo,
                        builder: (context, snapshot) => Text(
                          '${l10n.appSettingsVersion}: ${snapshot.data?.version ?? '—'}',
                          key: const Key('app-version'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l10n.appSettingsAboutDescription),
            const Divider(height: 24),
            Text(l10n.appSettingsDeveloper, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appSettingsContact,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 4),
                      const SelectableText(
                        'info@sanguina.com.ar',
                        key: Key('app-contact-email'),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.appSettingsCopyEmail,
                  onPressed: _copyEmail,
                  icon: const Icon(Icons.copy_outlined),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(l10n.appPrivacyTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(l10n.appPrivacyNotice, style: theme.textTheme.bodySmall),
          ],
        );
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 1000 &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.3;
            return SingleChildScrollView(
              key: const Key('application-settings-scroll'),
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 32 : 20,
                vertical: 28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      const SizedBox(height: 24),
                      if (widget.onOpenStoreProfile != null) ...[
                        _StoreProfileEntry(onOpen: widget.onOpenStoreProfile!),
                        const SizedBox(height: 18),
                      ],
                      if (widget.onOpenAccess != null) ...[
                        _SettingsSection(
                          title: l10n.accessSettingsTitle,
                          icon: Icons.shield_outlined,
                          children: [
                            Text(
                              widget.protectionEnabled
                                  ? l10n.accessProtectionOn
                                  : l10n.accessProtectionOff,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.accessSettingsHint,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: OutlinedButton.icon(
                                key: const Key('open-access-settings'),
                                onPressed: _saving ? null : widget.onOpenAccess,
                                icon: const Icon(
                                  Icons.manage_accounts_outlined,
                                ),
                                label: Text(
                                  widget.protectionEnabled
                                      ? l10n.accessSettingsTitle
                                      : l10n.accessEnableProtection,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (widget.onOpenActivity != null) ...[
                        _SettingsSection(
                          title: l10n.auditTitle,
                          icon: Icons.history,
                          children: [
                            Text(l10n.auditDescription),
                            const SizedBox(height: 12),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: OutlinedButton.icon(
                                onPressed: _saving
                                    ? null
                                    : widget.onOpenActivity,
                                icon: const Icon(Icons.history),
                                label: Text(l10n.auditTitle),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (controller.readFailure) ...[
                        _SettingsSection(
                          title: l10n.appSettingsReset,
                          icon: Icons.warning_amber_rounded,
                          children: [
                            Text(l10n.appSettingsCorruptWarning),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton(
                                onPressed: _saving ? null : _reset,
                                child: Text(l10n.appSettingsReset),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (storageMaintenanceAvailable) ...[
                        _SettingsSection(
                          title: l10n.backupTitle,
                          icon: Icons.save_outlined,
                          children: [
                            if (widget.onOpenAccess != null) ...[
                              Text(
                                l10n.accessBackupHint,
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                            ],
                            StorageMaintenance(enabled: !_saving),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  appearance,
                                  const SizedBox(height: 18),
                                  language,
                                  const SizedBox(height: 18),
                                  about,
                                ],
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  regional,
                                  const SizedBox(height: 18),
                                  pointOfSale,
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        appearance,
                        const SizedBox(height: 18),
                        language,
                        const SizedBox(height: 18),
                        regional,
                        const SizedBox(height: 18),
                        pointOfSale,
                        const SizedBox(height: 18),
                        about,
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _copyEmail() async {
    final l10n = AppLocalizations.of(context)!;
    String message;
    try {
      await Clipboard.setData(
        const ClipboardData(text: 'info@sanguina.com.ar'),
      );
      message = l10n.appSettingsEmailCopied;
    } catch (_) {
      message = l10n.appSettingsEmailCopyFailed;
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showCurrencies() {
    final packs = ref.read(countryPackCatalogProvider).packs.toList()
      ..sort((a, b) => a.currency.code.compareTo(b.currency.code));
    showDialog<void>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(l10n.appSettingsSupportedCurrencies),
          content: SizedBox(
            width: 480,
            height: 380,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.appSettingsSupportedCurrenciesHint),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: packs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final currency = packs[index].currency;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(currencyName(l10n, currency.code)),
                        trailing: Text(currency.code),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.close),
            ),
          ],
        );
      },
    );
  }
}

/// A single destination rather than a nested form among device preferences.
final class _StoreProfileEntry extends StatelessWidget {
  const _StoreProfileEntry({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: theme.dividerColor),
    );
    return Material(
      color: theme.colorScheme.surface,
      shape: shape,
      child: InkWell(
        key: const Key('open-store-profile'),
        customBorder: shape,
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.storeProfileTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.storeProfileEntryDescription,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: l10n.storeProfileOpen,
                child: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }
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
  Widget build(BuildContext context) {
    final control = InputDecorator(
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: current,
          items: [
            for (final item in options)
              DropdownMenuItem<T>(
                value: item.$1,
                child: Text(item.$2, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged == null
              ? null
              : (value) {
                  if (value != null) {
                    onChanged!(value);
                  }
                },
        ),
      ),
    );
    final caption = Text(label, style: Theme.of(context).textTheme.bodyMedium);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 420 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
          return Row(
            children: [
              Expanded(child: caption),
              const SizedBox(width: 14),
              Expanded(flex: 2, child: control),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [caption, const SizedBox(height: 8), control],
        );
      },
    );
  }
}
