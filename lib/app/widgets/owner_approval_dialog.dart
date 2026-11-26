import 'package:material_ui/material_ui.dart';

import '../../features/access/domain/access_policy.dart';
import '../../features/access/domain/commercial_access.dart';
import '../../features/access/presentation/access_controller.dart';
import '../../features/access/presentation/access_fields.dart';
import '../../l10n/generated/app_localizations.dart';

OwnerApprovalPrompt? ownerApprovalPrompt(
  BuildContext context,
  CommercialAccess scope,
  AccessController? controller,
) {
  if (controller == null) return null;
  return (request, summary) async {
    if (!context.mounted || !scope.canRequest(request.action)) return null;
    return showDialog<OperationApproval>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _OwnerApprovalDialog(
        verify: (password) =>
            controller.approveOperation(scope, request, password),
        summary: summary,
      ),
    );
  };
}

final class _OwnerApprovalDialog extends StatefulWidget {
  const _OwnerApprovalDialog({required this.verify, required this.summary});
  final Future<OperationApproval> Function(String) verify;
  final String summary;

  @override
  State<_OwnerApprovalDialog> createState() => _OwnerApprovalDialogState();
}

final class _OwnerApprovalDialogState extends State<_OwnerApprovalDialog> {
  final _password = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (_busy || _password.text.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final password = _password.text;
    _password.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final grant = await widget.verify(password);
      if (mounted) {
        setState(() => _busy = false);
        Navigator.of(context).pop(grant);
      }
    } on AccessException catch (error) {
      if (mounted) setState(() => _error = accessError(l10n, error));
    } on Object {
      if (mounted) setState(() => _error = l10n.accessOwnerRequired);
    } finally {
      if (mounted && _busy) {
        setState(() => _busy = false);
        _focus.requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.accessApprovalTitle),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.accessApprovalHint),
              const SizedBox(height: 12),
              Material(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    widget.summary,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AccessSecretField(
                controller: _password,
                focusNode: _focus,
                label: l10n.accessOwnerPassword,
                enabled: !_busy,
                onSubmit: _approve,
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                AccessFeedback(error),
              ],
              if (_busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _busy ? null : _approve,
            child: Text(l10n.accessApprovalTitle),
          ),
        ],
      ),
    );
  }
}
