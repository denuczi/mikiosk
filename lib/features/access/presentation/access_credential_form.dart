import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../data/access_credentials.dart';
import '../domain/access_policy.dart';
import 'access_controller.dart';
import 'access_fields.dart';

enum AccessFormKind {
  enroll,
  recover,
  addCashier,
  resetPin,
  deactivate,
  changePassword,
  rotateKey,
  enableProtection,
  disableProtection,
  idleTimeout,
}

/// Forms are removed on lock or successful credential changes; no secret is
/// retained in the controller or in restored widget state.
final class AccessCredentialForm extends StatefulWidget {
  const AccessCredentialForm({
    required this.controller,
    required this.kind,
    this.target,
    this.onCancel,
    this.onCompleted,
    super.key,
  });

  final AccessController controller;
  final AccessFormKind kind;
  final OperatorProfile? target;
  final VoidCallback? onCancel;
  final VoidCallback? onCompleted;

  @override
  State<AccessCredentialForm> createState() => _AccessCredentialFormState();
}

final class _AccessCredentialFormState extends State<AccessCredentialForm> {
  final _name = TextEditingController();
  final _current = TextEditingController();
  final _replacement = TextEditingController();
  final _confirmation = TextEditingController();
  RecoveryKey? _key;
  bool _saved = false;
  bool _submitted = false;
  bool _invalid = false;
  late int _idleMinutes = widget.controller.idleTimeout.inMinutes;

  AccessFormKind get _kind => widget.kind;
  bool get _hasKey => switch (_kind) {
    AccessFormKind.enroll ||
    AccessFormKind.recover ||
    AccessFormKind.rotateKey => true,
    _ => false,
  };
  bool get _hasName =>
      _kind == AccessFormKind.enroll || _kind == AccessFormKind.addCashier;
  bool get _hasReplacement => switch (_kind) {
    AccessFormKind.deactivate ||
    AccessFormKind.rotateKey ||
    AccessFormKind.enableProtection ||
    AccessFormKind.disableProtection ||
    AccessFormKind.idleTimeout => false,
    _ => true,
  };
  bool get _pin =>
      _kind == AccessFormKind.addCashier || _kind == AccessFormKind.resetPin;

  @override
  void initState() {
    super.initState();
    if (_hasKey) _key = RecoveryKey.generate();
  }

  @override
  void dispose() {
    _name.dispose();
    _current.dispose();
    _replacement.dispose();
    _confirmation.dispose();
    _key = null;
    super.dispose();
  }

  Future<void> _submit() async {
    final controller = widget.controller;
    if (controller.busy) {
      return;
    }
    try {
      if (_hasName && (_name.text.trim().isEmpty || _name.text.length > 160)) {
        throw const AccessException(AccessIssue.invalidInput);
      }
      if (_kind != AccessFormKind.enroll && _current.text.isEmpty) {
        throw const AccessException(AccessIssue.invalidInput);
      }
      if (_hasReplacement) {
        validateNewCredential(
          _pin ? OperatorRole.cashier : OperatorRole.owner,
          _replacement.text,
        );
        if (_replacement.text != _confirmation.text) {
          throw const AccessException(AccessIssue.invalidInput);
        }
      }
      if (_hasKey && !_saved) {
        throw const AccessException(AccessIssue.invalidInput);
      }
    } on AccessException {
      setState(() {
        _invalid = true;
        _submitted = false;
      });
      return;
    }
    setState(() {
      _invalid = false;
      _submitted = true;
    });
    final current = _current.text;
    final replacement = _replacement.text;
    // Clear the current credential even on failure. The new recovery key is
    // deliberately kept until success or explicit cancellation.
    _current.clear();
    final result = await switch (_kind) {
      AccessFormKind.enroll => controller.enroll(
        _name.text,
        replacement,
        _key!,
      ),
      AccessFormKind.recover => controller.recover(current, replacement, _key!),
      AccessFormKind.addCashier => controller.addCashier(
        current,
        _name.text,
        replacement,
      ),
      AccessFormKind.resetPin => controller.resetPin(
        current,
        widget.target!.id,
        replacement,
      ),
      AccessFormKind.deactivate => controller.deactivate(
        current,
        widget.target!.id,
      ),
      AccessFormKind.changePassword => controller.changePassword(
        current,
        replacement,
      ),
      AccessFormKind.rotateKey => controller.rotateKey(current, _key!),
      AccessFormKind.enableProtection => controller.setProtection(
        current,
        enabled: true,
      ),
      AccessFormKind.disableProtection => controller.setProtection(
        current,
        enabled: false,
      ),
      AccessFormKind.idleTimeout => controller.setIdleMinutes(
        current,
        _idleMinutes,
      ),
    };
    if (!mounted) {
      return;
    }
    if (result) {
      _replacement.clear();
      _confirmation.clear();
      widget.onCompleted?.call();
    }
  }

  String _title(AppLocalizations l10n) => switch (_kind) {
    AccessFormKind.enroll => l10n.accessSetupTitle,
    AccessFormKind.recover => l10n.accessRecoverTitle,
    AccessFormKind.addCashier => l10n.accessAddCashier,
    AccessFormKind.resetPin => l10n.accessResetPin,
    AccessFormKind.deactivate => l10n.accessDeactivate,
    AccessFormKind.changePassword => l10n.accessChangePassword,
    AccessFormKind.rotateKey => l10n.accessRotateKey,
    AccessFormKind.enableProtection => l10n.accessEnableProtection,
    AccessFormKind.disableProtection => l10n.accessDisableProtection,
    AccessFormKind.idleTimeout => l10n.accessIdleTimeout,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = widget.controller;
    final theme = Theme.of(context);
    final busy = controller.busy;
    final failure = controller.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onCancel != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: busy ? null : widget.onCancel,
              icon: const Icon(Icons.arrow_back),
              label: Text(l10n.accessBack),
            ),
          ),
        Text(_title(l10n), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        if (widget.target != null)
          Text(widget.target!.name, style: theme.textTheme.titleMedium),
        Text(switch (_kind) {
          AccessFormKind.enroll => l10n.accessSetupHint,
          AccessFormKind.recover => l10n.accessRecoveryHint,
          AccessFormKind.deactivate => l10n.accessDeactivateHint,
          AccessFormKind.disableProtection => l10n.accessDisableHint,
          _ => l10n.accessManageHint,
        }, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 24),
        if (_hasName) ...[
          TextField(
            controller: _name,
            enabled: !busy,
            maxLength: 160,
            decoration: InputDecoration(labelText: l10n.accessName),
          ),
          const SizedBox(height: 12),
        ],
        if (_kind != AccessFormKind.enroll) ...[
          AccessSecretField(
            controller: _current,
            enabled: !busy,
            maxCodeUnits: _kind == AccessFormKind.recover ? 64 : 256,
            label: _kind == AccessFormKind.recover
                ? l10n.accessRecoveryKey
                : l10n.accessOwnerPassword,
          ),
          const SizedBox(height: 12),
        ],
        if (_kind == AccessFormKind.idleTimeout) ...[
          DropdownButtonFormField<int>(
            initialValue: _idleMinutes,
            decoration: InputDecoration(labelText: l10n.accessIdleTimeout),
            items: [
              for (final minutes in controller.idleChoices)
                DropdownMenuItem(value: minutes, child: Text('$minutes min')),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value != null) setState(() => _idleMinutes = value);
                  },
          ),
          const SizedBox(height: 16),
        ],
        if (_hasReplacement) ...[
          AccessSecretField(
            controller: _replacement,
            enabled: !busy,
            pin: _pin,
            label: _pin ? l10n.accessNewPin : l10n.accessNewPassword,
          ),
          const SizedBox(height: 6),
          Text(
            _pin ? l10n.accessPinRules : l10n.accessPasswordRules,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          AccessSecretField(
            controller: _confirmation,
            enabled: !busy,
            pin: _pin,
            label: l10n.accessConfirmCredential,
          ),
          const SizedBox(height: 16),
        ],
        if (_key != null) ...[
          _RecoveryPanel(
            value: _key!.formatted,
            saved: _saved,
            onChanged: busy
                ? null
                : (value) => setState(() => _saved = value ?? false),
          ),
          const SizedBox(height: 16),
        ],
        if (_invalid || (_submitted && failure != null)) ...[
          AccessFeedback(
            _invalid ? l10n.accessInvalidInput : accessError(l10n, failure!),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: busy || (_hasKey && !_saved) ? null : _submit,
          child: Text(busy ? l10n.accessBusy : l10n.accessConfirmAction),
        ),
      ],
    );
  }
}

final class _RecoveryPanel extends StatefulWidget {
  const _RecoveryPanel({
    required this.value,
    required this.saved,
    required this.onChanged,
  });

  final String value;
  final bool saved;
  final ValueChanged<bool?>? onChanged;

  @override
  State<_RecoveryPanel> createState() => _RecoveryPanelState();
}

final class _RecoveryPanelState extends State<_RecoveryPanel> {
  bool _copying = false;
  bool? _copied;

  @override
  void didUpdateWidget(covariant _RecoveryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _copied = null;
    }
  }

  Future<void> _copy() async {
    if (_copying || widget.onChanged == null) {
      return;
    }
    final value = widget.value;
    setState(() {
      _copying = true;
      _copied = null;
    });
    var copied = false;
    try {
      await Clipboard.setData(ClipboardData(text: value));
      copied = true;
    } catch (_) {
      // Keep the key selectable when the OS clipboard is unavailable.
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _copying = false;
      _copied = widget.value == value ? copied : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.key_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.accessRecoveryKey,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.accessKeepKey),
            const SizedBox(height: 12),
            SelectableText(
              widget.value,
              style: theme.textTheme.titleLarge?.copyWith(letterSpacing: 1.2),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _copying || widget.onChanged == null ? null : _copy,
              icon: const Icon(Icons.copy_outlined),
              label: Text(l10n.accessCopyRecoveryKey),
            ),
            if (_copied != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _copied!
                      ? l10n.accessRecoveryKeyCopied
                      : l10n.accessRecoveryKeyCopyFailed,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _copied!
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            CheckboxListTile(
              value: widget.saved,
              onChanged: widget.onChanged,
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.accessKeySaved),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
    );
  }
}
