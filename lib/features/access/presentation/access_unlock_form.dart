import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/access_policy.dart';
import 'access_controller.dart';
import 'access_fields.dart';

final class AccessUnlockForm extends StatefulWidget {
  const AccessUnlockForm({
    required this.controller,
    required this.onRecover,
    super.key,
  });
  final AccessController controller;
  final VoidCallback onRecover;

  @override
  State<AccessUnlockForm> createState() => _AccessUnlockFormState();
}

final class _AccessUnlockFormState extends State<AccessUnlockForm> {
  final _credential = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  OperatorProfile? _selected;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final active = widget.controller.profiles
        .where(
          (profile) =>
              profile.active &&
              (widget.controller.enabled || profile.role == OperatorRole.owner),
        )
        .toList();
    if (active.length == 1) {
      _selected = active.single;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.controller.busy) {
          _focus.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _credential.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final profile = _selected;
    if (profile == null || widget.controller.busy || _credential.text.isEmpty) {
      return;
    }
    setState(() => _submitted = true);
    final credential = _credential.text;
    _credential.clear();
    await widget.controller.unlock(profile.id, credential);
  }

  void _select(OperatorProfile profile) {
    _credential.clear();
    setState(() {
      _selected = profile;
      _submitted = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.controller.busy && _selected?.id == profile.id) {
        _focus.requestFocus();
      }
    });
  }

  void _digit(String digit) {
    final text = _credential.text;
    if (digit == 'back') {
      if (text.isNotEmpty) {
        _credential.text = text.substring(0, text.length - 1);
      }
    } else if (text.length < 8) {
      _credential.text = '$text$digit';
    }
    _credential.selection = TextSelection.collapsed(
      offset: _credential.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = widget.controller;
    final busy = controller.busy;
    final profile = _selected;
    final pin = profile?.role == OperatorRole.cashier;
    final failure = controller.failure;
    final active = controller.profiles
        .where(
          (person) =>
              person.active &&
              (controller.enabled || person.role == OperatorRole.owner),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.accessUnlockTitle, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(l10n.accessSelectProfile, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 20),
        if (controller.credentialChanged) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              l10n.accessChangesSaved,
              style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 230),
          child: Scrollbar(
            controller: _scroll,
            child: ListView.builder(
              controller: _scroll,
              primary: false,
              shrinkWrap: true,
              itemCount: active.length,
              itemBuilder: (context, index) {
                final person = active[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: profile?.id == person.id
                          ? theme.colorScheme.primaryContainer
                          : null,
                      foregroundColor: profile?.id == person.id
                          ? theme.colorScheme.onPrimaryContainer
                          : null,
                      padding: const EdgeInsets.all(12),
                    ),
                    onPressed: busy ? null : () => _select(person),
                    child: Row(
                      children: [
                        Icon(
                          person.role == OperatorRole.owner
                              ? Icons.admin_panel_settings_outlined
                              : Icons.person_outline,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                person.name,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                person.role == OperatorRole.owner
                                    ? l10n.accessOwner
                                    : l10n.accessCashier,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (profile?.id == person.id)
                          const Icon(Icons.check_circle_outline),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (profile != null) ...[
          const SizedBox(height: 12),
          AccessSecretField(
            controller: _credential,
            enabled: !busy,
            pin: pin,
            label: pin ? l10n.accessPin : l10n.accessOwnerPassword,
            onSubmit: _unlock,
            focusNode: _focus,
          ),
          if (pin) ...[
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: 240,
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.65,
                  children: [
                    for (final digit in [
                      '1',
                      '2',
                      '3',
                      '4',
                      '5',
                      '6',
                      '7',
                      '8',
                      '9',
                      'clear',
                      '0',
                      'back',
                    ])
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: busy
                            ? null
                            : () {
                                if (digit == 'clear') {
                                  _credential.clear();
                                } else {
                                  _digit(digit);
                                }
                              },
                        child: switch (digit) {
                          'clear' => Icon(
                            Icons.clear,
                            semanticLabel: l10n.accessClear,
                          ),
                          'back' => Icon(
                            Icons.backspace_outlined,
                            semanticLabel: l10n.accessEraseDigit,
                          ),
                          _ => Text(digit, style: theme.textTheme.titleMedium),
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_submitted && failure != null) ...[
            AccessFeedback(accessError(l10n, failure)),
            const SizedBox(height: 12),
          ],
          FilledButton(
            onPressed: busy ? null : _unlock,
            child: Text(busy ? l10n.accessBusy : l10n.accessUnlock),
          ),
          if (pin) ...[
            const SizedBox(height: 10),
            Text(
              l10n.accessForgotPin,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy ? null : widget.onRecover,
          child: Text(l10n.accessForgotPassword),
        ),
      ],
    );
  }
}
