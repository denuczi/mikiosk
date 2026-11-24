import 'package:material_ui/material_ui.dart';

/// Shared desktop columns for administrative rules. Compact layouts keep every
/// field labeled rather than squeezing text or requiring horizontal scrolling.
final class ManagementRuleList extends StatelessWidget {
  const ManagementRuleList({
    required this.labels,
    required this.actionsLabel,
    required this.itemCount,
    required this.itemBuilder,
    super.key,
  });

  final List<String> labels;
  final String actionsLabel;
  final int itemCount;
  final ManagementRuleEntry Function(int index) itemBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final theme = Theme.of(context);
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1, 3);
      final wide = constraints.maxWidth >= 900 * scale;
      final headerStyle = theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: _columns(
                cells: [
                  for (final label in labels) Text(label, style: headerStyle),
                ],
                actions: Text(
                  actionsLabel,
                  textAlign: TextAlign.end,
                  style: headerStyle,
                ),
              ),
            ),
          ],
          Expanded(
            child: ListView.separated(
              itemCount: itemCount,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final entry = itemBuilder(index);
                final actions = Wrap(
                  alignment: WrapAlignment.end,
                  children: entry.actions,
                );
                final values = [
                  for (var i = 0; i < entry.values.length; i++)
                    Text(
                      entry.values[i],
                      style: i <= 1
                          ? theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            )
                          : theme.textTheme.bodyMedium,
                    ),
                ];
                return Material(
                  color: theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.dividerColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: wide
                        ? _columns(cells: values, actions: actions)
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final fieldWidth =
                                  constraints.maxWidth >= 360 * scale
                                  ? (constraints.maxWidth - 16) / 2
                                  : constraints.maxWidth;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  values.first,
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 12,
                                    children: [
                                      for (var i = 1; i < values.length; i++)
                                        SizedBox(
                                          width: fieldWidth,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                labels[i],
                                                style: headerStyle,
                                              ),
                                              const SizedBox(height: 4),
                                              values[i],
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  actions,
                                ],
                              );
                            },
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );

  Widget _columns({required List<Widget> cells, required Widget actions}) =>
      Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: i == 0 ? 3 : (i == 1 || i == cells.length - 1 ? 2 : 3),
              child: Padding(
                padding: EdgeInsets.only(right: i == cells.length - 1 ? 8 : 14),
                child: cells[i],
              ),
            ),
          SizedBox(width: 108, child: actions),
        ],
      );
}

final class ManagementRuleEntry {
  const ManagementRuleEntry({required this.values, required this.actions});

  final List<String> values;
  final List<Widget> actions;
}
