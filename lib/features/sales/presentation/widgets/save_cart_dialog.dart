import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';

/// Outcome of submitting the park-cart form, decided by the owning workspace.
enum SaveCartOutcome { saved, invalidName, failed }

/// Transient form that names the active cart before parking it.
///
/// Validation and persistence stay in the workspace; this dialog only collects
/// the title and reflects the outcome. It owns its controller so nothing leaks
/// into the workspace, and it always closes through the navigator, leaving no
/// lingering barrier over the catalog.
final class SaveCartDialog extends StatefulWidget {
  const SaveCartDialog({
    required this.initialName,
    required this.onSave,
    super.key,
  });

  final String initialName;
  final Future<SaveCartOutcome> Function(String name) onSave;

  @override
  State<SaveCartDialog> createState() => _SaveCartDialogState();
}

final class _SaveCartDialogState extends State<SaveCartDialog> {
  late final TextEditingController _name;
  bool _invalid = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final outcome = await widget.onSave(_name.text);
    if (!mounted) return;
    switch (outcome) {
      case SaveCartOutcome.saved:
        Navigator.of(context).pop();
      case SaveCartOutcome.invalidName:
        setState(() {
          _invalid = true;
          _saving = false;
        });
      case SaveCartOutcome.failed:
        // The workspace reports the persistence error; keep the form open.
        setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      key: const Key('save-cart-panel'),
      scrollable: true,
      insetPadding: const EdgeInsets.all(20),
      titleTextStyle: theme.textTheme.titleMedium,
      title: Text(l10n.saveCartTitle),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.saveCartExplanation, style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              l10n.cartSaveHint,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('park-draft-title'),
              controller: _name,
              autofocus: true,
              maxLength: 120,
              maxLines: 1,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_invalid) setState(() => _invalid = false);
              },
              onSubmitted: (_) => unawaited(_submit()),
              decoration: InputDecoration(
                labelText: l10n.savedCartName,
                errorText: _invalid ? l10n.savedCartNameInvalid : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton.icon(
          key: const Key('confirm-save-cart'),
          onPressed: _saving ? null : _submit,
          icon: const Icon(Icons.check_rounded),
          label: Text(l10n.saveAndStartNewCart),
        ),
      ],
    );
  }
}
