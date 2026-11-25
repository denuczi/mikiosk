import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/data/backup_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'commerce_editor_dialog.dart';

enum StorageOperation { backup, restore, reset }

/// All maintenance dialogs share the bounded, scrollable editor shell used
/// elsewhere in the application. The footer stays reachable at small heights.
Widget _maintenanceDialog(
  BuildContext context, {
  required String title,
  required List<Widget> children,
  required List<Widget> actions,
  bool blocked = false,
}) {
  final theme = Theme.of(context);
  return Theme(
    data: theme.copyWith(
      dialogTheme: theme.dialogTheme.copyWith(
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
    ),
    child: CommerceEditorDialog(
      title: title,
      maxWidth: 520,
      busy: blocked,
      actions: actions,
      children: children,
    ),
  );
}

Widget _notice(
  BuildContext context,
  IconData icon,
  String message, {
  bool danger = false,
}) {
  final colors = Theme.of(context).colorScheme;
  final foreground = danger ? colors.error : colors.onSurfaceVariant;
  return DecoratedBox(
    decoration: BoxDecoration(
      color: danger
          ? colors.error.withValues(alpha: .08)
          : colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 24),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}

Future<bool> confirmStorageRestore(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (context) => _maintenanceDialog(
          context,
          title: l.backupRestore,
          children: [_notice(context, Icons.restore, l.backupRestoreWarning)],
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.backupCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.backupRestore),
            ),
          ],
        ),
      ) ==
      true;
}

/// Require both confirmations and the localized phrase. Ignore only leading
/// and trailing whitespace; case and internal characters remain significant.
Future<bool> confirmFactoryReset(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => _maintenanceDialog(
      context,
      title: l.backupReset,
      children: [
        _notice(
          context,
          Icons.warning_amber_rounded,
          l.backupResetWarning,
          danger: true,
        ),
        const SizedBox(height: 12),
        Text(l.backupResetNoAutomaticBackup),
      ],
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.backupCancel),
        ),
        FilledButton(
          key: const Key('factory-reset-continue'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.backupContinue),
        ),
      ],
    ),
  );
  if (accepted != true || !context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        builder: (_) => _ResetConfirmation(phrase: l.backupResetPhrase),
      ) ==
      true;
}

final class _ResetConfirmation extends StatefulWidget {
  const _ResetConfirmation({required this.phrase});
  final String phrase;
  @override
  State<_ResetConfirmation> createState() => _ResetConfirmationState();
}

final class _ResetConfirmationState extends State<_ResetConfirmation> {
  String _typed = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return _maintenanceDialog(
      context,
      title: l.backupResetConfirmTitle,
      children: [
        Text(l.backupTypePhrase),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              widget.phrase,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('factory-reset-phrase'),
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: l.backupConfirmationLabel),
          onChanged: (value) => setState(() => _typed = value),
        ),
      ],
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.backupCancel),
        ),
        FilledButton(
          key: const Key('factory-reset-final'),
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: _typed.trim() == widget.phrase
              ? () => Navigator.pop(context, true)
              : null,
          child: Text(l.backupReset),
        ),
      ],
    );
  }
}

enum _Phase { working, ready, failed, closing }

void _terminateProcess() => exit(0);

/// A staged replacement is already durable before entering the ready phase.
/// Closing must not run the operation again or wait forever for a Drift
/// executor with live subscriptions. The OS releases handles on process exit;
/// the staged generation is activated during the next startup.
final class StorageMaintenanceProgress extends StatefulWidget {
  const StorageMaintenanceProgress({
    required this.operation,
    required this.work,
    required this.closeDatabase,
    this.terminate = _terminateProcess,
    this.closeTimeout = const Duration(seconds: 5),
    super.key,
  });
  final StorageOperation operation;
  final Future<String?> Function() work;
  final Future<void> Function() closeDatabase;
  final VoidCallback terminate;
  final Duration closeTimeout;
  @override
  State<StorageMaintenanceProgress> createState() =>
      _StorageMaintenanceProgressState();
}

final class _StorageMaintenanceProgressState
    extends State<StorageMaintenanceProgress> {
  _Phase _phase = _Phase.working;
  BackupIssue? _issue;
  String? _path;
  bool get _restart => widget.operation != StorageOperation.backup;

  @override
  void initState() {
    super.initState();
    unawaited(_execute());
  }

  Future<void> _execute() async {
    try {
      final path = await widget.work();
      if (mounted) {
        setState(() {
          _path = path;
          _phase = _Phase.ready;
        });
      }
    } on BackupException catch (error) {
      if (mounted) {
        setState(() {
          _issue = error.issue;
          _phase = _Phase.failed;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _phase = _Phase.failed);
    }
  }

  Future<void> _close() async {
    if (_phase != _Phase.ready || !_restart) return;
    setState(() => _phase = _Phase.closing);
    try {
      await Future<void>.sync(widget.closeDatabase)
          .timeout(widget.closeTimeout);
    } on TimeoutException {
      stderr.writeln(
        'Mikiosk: database close timed out after storage replacement was staged.',
      );
    } catch (_) {
      stderr.writeln(
        'Mikiosk: database close failed after storage replacement was staged.',
      );
    } finally {
      widget.terminate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final title = switch (widget.operation) {
      StorageOperation.backup => l.backupCreate,
      StorageOperation.restore => l.backupRestore,
      StorageOperation.reset => l.backupReset,
    };
    final message = switch (_phase) {
      _Phase.working => switch (widget.operation) {
        StorageOperation.backup => l.backupCreating,
        StorageOperation.restore => l.backupRestoring,
        StorageOperation.reset => l.backupResetting,
      },
      _Phase.closing => l.backupClosing,
      _Phase.failed => switch (_issue) {
        BackupIssue.pending => l.backupPending,
        BackupIssue.incompatible => l.backupIncompatible,
        BackupIssue.invalid => l.backupInvalid,
        BackupIssue.missingFile => l.backupMissing,
        BackupIssue.limit => l.backupLimit,
        BackupIssue.destination => l.backupDestination,
        null => l.backupFailure,
      },
      _Phase.ready => switch (widget.operation) {
        StorageOperation.backup => l.backupSaved,
        StorageOperation.restore => l.backupRestoreReady,
        StorageOperation.reset => l.backupResetReady,
      },
    };
    final processing = _phase == _Phase.working || _phase == _Phase.closing;
    return _maintenanceDialog(
      context,
      title: _phase == _Phase.closing ? l.backupClosingTitle : title,
      blocked: processing || (_phase == _Phase.ready && _restart),
      children: [
        if (processing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 16),
          Text(message),
        ] else ...[
          _notice(
            context,
            _phase == _Phase.failed
                ? Icons.error_outline
                : Icons.check_circle_outline,
            message,
            danger: _phase == _Phase.failed,
          ),
          if (_path != null) ...[
            const SizedBox(height: 12),
            SelectableText(
              _path!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ],
      actions: [
        if (_phase == _Phase.ready && _restart)
          FilledButton(
            key: const Key('storage-close-app'),
            onPressed: _close,
            child: Text(l.backupCloseApp),
          )
        else if (!processing)
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.backupClose),
          ),
      ],
    );
  }
}
