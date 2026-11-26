import 'package:material_ui/material_ui.dart';

import '../../features/access/domain/access_policy.dart';
import '../../l10n/generated/app_localizations.dart';

enum _SessionAction { account, switchUser, lock }

final class WorkspaceSessionMenu extends StatelessWidget {
  const WorkspaceSessionMenu({
    required this.operator,
    required this.expanded,
    required this.onAccount,
    required this.onLock,
    super.key,
  });

  final OperatorProfile operator;
  final bool expanded;
  final VoidCallback onAccount;
  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final owner = operator.role == OperatorRole.owner;
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      child: PopupMenuButton<_SessionAction>(
        key: const Key('workspace-account-menu'),
        tooltip:
            '${operator.name} · ${owner ? l10n.accessOwner : l10n.accessCashier}',
        onSelected: (action) {
          if (action == _SessionAction.account) {
            onAccount();
          } else {
            onLock();
          }
        },
        itemBuilder: (_) => [
          if (owner)
            PopupMenuItem(
              value: _SessionAction.account,
              child: Text(l10n.accessSettingsTitle),
            ),
          PopupMenuItem(
            value: _SessionAction.switchUser,
            child: Text(l10n.accessSwitch),
          ),
          PopupMenuItem(
            value: _SessionAction.lock,
            child: Text(l10n.accessLock),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                owner
                    ? Icons.admin_panel_settings_outlined
                    : Icons.person_outline,
                size: 22,
              ),
              if (expanded) ...[
                const SizedBox(width: 9),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        operator.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                      Text(
                        owner ? l10n.accessOwner : l10n.accessCashier,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.expand_more, size: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
