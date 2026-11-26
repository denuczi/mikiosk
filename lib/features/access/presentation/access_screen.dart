import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent;
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/mikiosk_brand.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/access_policy.dart';
import 'access_controller.dart';
import 'access_credential_form.dart';
import 'access_unlock_form.dart';

/// Standalone access flow. Commercial widgets are never mounted here.
final class AccessScreen extends StatefulWidget {
  const AccessScreen({
    required this.controller,
    this.production = false,
    this.onBack,
    super.key,
  });
  final bool production;
  final VoidCallback? onBack;
  final AccessController controller;

  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

final class _AccessScreenState extends State<AccessScreen> {
  bool _recovering = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    if (!widget.production) HardwareKeyboard.instance.addHandler(_keyboard);
  }

  @override
  void didUpdateWidget(covariant AccessScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      _recovering = false;
    }
  }

  bool _keyboard(KeyEvent event) {
    widget.controller.activity();
    return false;
  }

  void _changed() {
    if (!mounted) {
      return;
    }
    setState(() {
      if (widget.controller.operator != null ||
          !widget.controller.configured ||
          widget.controller.unavailable) {
        _recovering = false;
      }
    });
  }

  @override
  void dispose() {
    if (!widget.production) HardwareKeyboard.instance.removeHandler(_keyboard);
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  Widget _content() {
    final controller = widget.controller;
    if (controller.unavailable) {
      return const _Unavailable();
    }
    if (!controller.configured) {
      return AccessCredentialForm(
        controller: controller,
        kind: AccessFormKind.enroll,
      );
    }
    final operator = controller.operator;
    if (operator != null) {
      return _OperatorPanel(
        key: ValueKey(operator.id),
        controller: controller,
        operator: operator,
        production: widget.production,
      );
    }
    if (_recovering) {
      return AccessCredentialForm(
        controller: controller,
        kind: AccessFormKind.recover,
        onCancel: () => setState(() => _recovering = false),
        onCompleted: () => setState(() => _recovering = false),
      );
    }
    return AccessUnlockForm(
      controller: controller,
      onRecover: () => setState(() => _recovering = true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Listener(
          onPointerDown: widget.production
              ? null
              : (_) => widget.controller.activity(),
          onPointerSignal: widget.production
              ? null
              : (_) => widget.controller.activity(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final content = KeyedSubtree(
                key: ObjectKey(widget.controller),
                child: _content(),
              );
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 40 : 16,
                  vertical: 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wide ? 1040 : 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const MikioskBrand(size: 44),
                            const SizedBox(width: 10),
                            Text(
                              'Mikiosk',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (!widget.production)
                          Text(
                            l10n.accessPreviewNotice,
                            style: theme.textTheme.bodySmall,
                          ),
                        if (widget.onBack != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: widget.controller.busy
                                  ? null
                                  : widget.onBack,
                              icon: const Icon(Icons.arrow_back),
                              label: Text(l10n.accessBack),
                            ),
                          ),
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (wide) ...[
                              Expanded(
                                child: _AccessIntro(
                                  account: widget.onBack != null,
                                ),
                              ),
                              const SizedBox(width: 32),
                            ],
                            Expanded(
                              key: const ValueKey('access-content'),
                              flex: 2,
                              child: _AccessCard(child: content),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

final class _AccessCard extends StatelessWidget {
  const _AccessCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: Theme.of(context).dividerColor),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

final class _AccessIntro extends StatelessWidget {
  const _AccessIntro({required this.account});
  final bool account;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 36, right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              account ? Icons.manage_accounts_outlined : Icons.lock_outline,
              size: 32,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            account ? l10n.accessSettingsTitle : l10n.accessIntroTitle,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            account ? l10n.accessSettingsHint : l10n.accessIntroBody,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Icon(Icons.offline_bolt_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.accessOffline)),
            ],
          ),
        ],
      ),
    );
  }
}

final class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) =>
      Text(AppLocalizations.of(context)!.accessUnavailable);
}

final class _OperatorPanel extends StatefulWidget {
  const _OperatorPanel({
    required this.controller,
    required this.operator,
    required this.production,
    super.key,
  });
  final AccessController controller;
  final OperatorProfile operator;
  final bool production;

  @override
  State<_OperatorPanel> createState() => _OperatorPanelState();
}

final class _OperatorPanelState extends State<_OperatorPanel> {
  AccessFormKind? _kind;
  OperatorProfile? _target;

  void _open(AccessFormKind kind, [OperatorProfile? target]) => setState(() {
    _kind = kind;
    _target = target;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = widget.controller;
    final kind = _kind;
    if (kind != null && controller.canManage) {
      return AccessCredentialForm(
        key: ValueKey((kind, _target?.id)),
        controller: controller,
        kind: kind,
        target: _target,
        onCancel: () => setState(() {
          _kind = null;
          _target = null;
        }),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const CircleAvatar(child: Icon(Icons.person_outline)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.operator.name, style: theme.textTheme.titleLarge),
                  Text(
                    controller.canManage
                        ? l10n.accessOwner
                        : l10n.accessCashier,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: controller.lock,
              tooltip: l10n.accessLock,
              icon: const Icon(Icons.lock_outline),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l10n.accessSessionActive, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(l10n.accessIdleNotice),
        if (widget.production) ...[
          const SizedBox(height: 8),
          Text(
            controller.enabled
                ? l10n.accessProtectionOn
                : l10n.accessProtectionOff,
            style: theme.textTheme.titleSmall,
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: controller.lock,
          icon: const Icon(Icons.people_outline),
          label: Text(l10n.accessSwitch),
        ),
        if (controller.canManage) ...[
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Text(l10n.accessManageTitle, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _open(AccessFormKind.addCashier),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text(l10n.accessAddCashier),
          ),
          const SizedBox(height: 12),
          if (!controller.profiles.any(
            (profile) => profile.role == OperatorRole.cashier,
          ))
            Text(l10n.accessNoCashiers, style: theme.textTheme.bodyMedium),
          for (final profile in controller.profiles.where(
            (profile) => profile.role == OperatorRole.cashier,
          ))
            _CashierRow(
              profile: profile,
              onReset: () => _open(AccessFormKind.resetPin, profile),
              onDeactivate: () => _open(AccessFormKind.deactivate, profile),
            ),
          const Divider(),
          OutlinedButton(
            onPressed: () => _open(AccessFormKind.changePassword),
            child: Text(l10n.accessChangePassword),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _open(AccessFormKind.rotateKey),
            child: Text(l10n.accessRotateKey),
          ),
          if (widget.production) ...[
            const SizedBox(height: 16),
            const Divider(),
            OutlinedButton.icon(
              onPressed: () => _open(AccessFormKind.idleTimeout),
              icon: const Icon(Icons.timer_outlined),
              label: Text(
                '${l10n.accessIdleTimeout}: ${controller.idleTimeout.inMinutes} min',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _open(
                controller.enabled
                    ? AccessFormKind.disableProtection
                    : AccessFormKind.enableProtection,
              ),
              icon: Icon(
                controller.enabled ? Icons.lock_open : Icons.lock_outline,
              ),
              label: Text(
                controller.enabled
                    ? l10n.accessDisableProtection
                    : l10n.accessEnableProtection,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

final class _CashierRow extends StatelessWidget {
  const _CashierRow({
    required this.profile,
    required this.onReset,
    required this.onDeactivate,
  });
  final OperatorProfile profile;
  final VoidCallback onReset;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline),
              const SizedBox(width: 10),
              Expanded(child: Text(profile.name)),
              Text(profile.active ? l10n.accessActive : l10n.accessInactive),
            ],
          ),
          if (profile.active)
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: onReset,
                  child: Text(l10n.accessResetPin),
                ),
                TextButton(
                  onPressed: onDeactivate,
                  child: Text(l10n.accessDeactivate),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
