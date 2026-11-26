import 'package:material_ui/material_ui.dart';

/// A restrained, accessible prerequisite state for transactional workflows.
/// Uses theme tokens and wraps naturally at narrow widths and large text scales.
final class CashAccessNotice extends StatelessWidget {
  const CashAccessNotice({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    this.icon = Icons.account_balance_wallet_outlined,
    this.compact = false,
    this.actionKey = const Key('cash-access-action'),
    super.key,
  });

  final String title, description, actionLabel;
  final VoidCallback? onAction;
  final IconData icon;
  final bool compact;
  final Key actionKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Icon(icon, size: 28, color: colors.onPrimaryContainer),
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: compact ? TextAlign.start : TextAlign.center,
            style:
                (compact
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.headlineSmall)
                    ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        if (onAction != null) ...[
          const SizedBox(height: 24),
          FilledButton(
            key: actionKey,
            onPressed: onAction,
            child: Text(actionLabel, textAlign: TextAlign.center),
          ),
        ],
      ],
    );
    if (compact) return content;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: content,
        ),
      ),
    );
  }
}
