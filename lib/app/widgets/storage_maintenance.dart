import 'dart:io';
import 'dart:isolate';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/access/domain/access_policy.dart';
import '../../core/data/app_storage.dart';
import '../../core/data/backup_service.dart';
import '../../l10n/generated/app_localizations.dart';
import '../providers.dart';
import 'storage_maintenance_dialogs.dart';

export 'storage_maintenance_dialogs.dart' show confirmFactoryReset;

/// Keep isolate closures free of Widget/Ref/native database handles.
Future<void> createStorageBackup(BackupService service, String path) =>
    Isolate.run(() => service.create(File(path)));
Future<String> restoreStorageBackup(BackupService service, String path) =>
    Isolate.run(() => service.restore(File(path)));
Future<void> resetStorage(BackupService service) => Isolate.run(service.reset);

final class StorageMaintenance extends ConsumerStatefulWidget {
  const StorageMaintenance({
    this.restoreOnly = false,
    this.enabled = true,
    super.key,
  });
  final bool restoreOnly;
  final bool enabled;

  @override
  ConsumerState<StorageMaintenance> createState() => _StorageMaintenanceState();
}

final class _StorageMaintenanceState extends ConsumerState<StorageMaintenance> {
  bool _busy = false;
  bool get _enabled => !_busy && widget.enabled;
  static const _type = XTypeGroup(
    label: 'Mikiosk backup',
    extensions: [BackupService.extension],
  );

  Future<void> _run(StorageOperation operation) async {
    if (!_enabled || !storageMaintenanceAvailable) return;
    final access = ref.read(commercialAccessProvider);
    final accessControls = ref.read(workspaceAccessControlsProvider);
    if (accessControls?.maintenanceBusy == true) return;
    var maintenanceHeld = false;
    final permission = operation == StorageOperation.reset
        ? AccessAction.resetStore
        : AccessAction.manageBackups;
    if (!access.allows(permission)) return;
    final l = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      String? path;
      if (operation == StorageOperation.backup) {
        final selected = await getSaveLocation(
          suggestedName:
              'mikiosk-${DateTime.now().toUtc().microsecondsSinceEpoch}.${BackupService.extension}',
          acceptedTypeGroups: const [_type],
        );
        if (selected == null) return;
        path = selected.path;
        if (!path.toLowerCase().endsWith('.${BackupService.extension}')) {
          path = '$path.${BackupService.extension}';
        }
      } else if (operation == StorageOperation.restore) {
        final selected = await openFile(acceptedTypeGroups: const [_type]);
        if (selected == null) return;
        path = selected.path;
      }
      if (!mounted) return;
      if (operation == StorageOperation.reset) {
        if (!await confirmFactoryReset(context) || !mounted) return;
      } else if (operation == StorageOperation.restore) {
        if (!await confirmStorageRestore(context) || !mounted) return;
      }
      final database = ref.read(appDatabaseProvider);
      await database.customSelect('SELECT 1').get();
      final service = BackupService(
        root: await resolveStorageRoot(),
        active: await resolveAppStorageDirectory(),
        schemaVersion: database.schemaVersion,
      );
      if (!mounted) return;
      access.require(permission);
      final work = switch (operation) {
        StorageOperation.backup => () async {
          access.require(permission);
          await createStorageBackup(service, path!);
          return path;
        },
        StorageOperation.restore => () {
          access.require(permission);
          return restoreStorageBackup(service, path!);
        },
        StorageOperation.reset => () async {
          access.require(permission);
          await resetStorage(service);
          return null;
        },
      };
      if (accessControls?.maintenanceBusy == true) return;
      if (accessControls != null) {
        accessControls.maintenanceBusy = true;
        maintenanceHeld = true;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => StorageMaintenanceProgress(
          operation: operation,
          work: work,
          closeDatabase: database.close,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.backupFailure)));
      }
    } finally {
      if (maintenanceHeld && accessControls != null) {
        accessControls.maintenanceBusy = false;
        accessControls.onMaintenanceFinished();
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (!storageMaintenanceAvailable ||
        !ref
            .watch(commercialAccessProvider)
            .allows(AccessAction.manageBackups)) {
      return const SizedBox.shrink();
    }
    if (widget.restoreOnly) {
      return Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          onPressed: _enabled ? () => _run(StorageOperation.restore) : null,
          icon: const Icon(Icons.restore),
          label: Text(l.backupRestore),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _MaintenanceAction(
            icon: Icons.save_outlined,
            title: l.backupCreateHeading,
            description: l.backupDescription,
            action: FilledButton.icon(
              onPressed: _enabled ? () => _run(StorageOperation.backup) : null,
              icon: const Icon(Icons.save_outlined),
              label: Text(l.backupCreate),
            ),
          ),
        ),
        const Divider(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _MaintenanceAction(
            icon: Icons.restore,
            title: l.backupRestoreHeading,
            description: l.backupRestoreDescription,
            action: OutlinedButton.icon(
              onPressed: _enabled ? () => _run(StorageOperation.restore) : null,
              icon: const Icon(Icons.restore),
              label: Text(l.backupRestore),
            ),
          ),
        ),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(
              color: theme.colorScheme.error.withValues(alpha: .35),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.backupDangerZone,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _MaintenanceAction(
                  icon: Icons.delete_forever_outlined,
                  title: l.backupReset,
                  description: l.backupResetDescription,
                  danger: true,
                  action: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                        color: theme.colorScheme.error.withValues(alpha: .55),
                      ),
                    ),
                    onPressed: _enabled
                        ? () => _run(StorageOperation.reset)
                        : null,
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: Text(l.backupReset),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Use the same trailing action column for each operation. Narrow layouts
/// wrap beneath their descriptions without imposing a minimum window width.
final class _MaintenanceAction extends StatelessWidget {
  const _MaintenanceAction({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    this.danger = false,
  });
  final IconData icon;
  final String title;
  final String description;
  final Widget action;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final heading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: danger
                ? colors.error.withValues(alpha: .09)
                : colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: danger ? colors.error : colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerRight, child: action),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 24),
            SizedBox(
              width: 300,
              child: Align(alignment: Alignment.centerRight, child: action),
            ),
          ],
        );
      },
    );
  }
}
