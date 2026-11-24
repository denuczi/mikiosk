import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Shared alignment and density for the two inventory lists. On narrow
/// workspaces the caller uses labeled values instead of shrinking columns.
abstract final class InventoryListLayout {
  static const stockColumns = [4, 2, 2, 2, 3];
  static const historyColumns = [4, 2, 2, 2, 3, 1];

  static bool wide(BuildContext context, double width, double minimum) =>
      width >= minimum * MediaQuery.textScalerOf(context).scale(1).clamp(1, 3);

  static TextStyle? muted(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

  static TextStyle? number(BuildContext context, {bool emphasized = false}) =>
      Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
        fontWeight: emphasized ? FontWeight.w700 : FontWeight.w400,
      );
}

final class InventoryColumns extends StatelessWidget {
  const InventoryColumns({required this.flex, required this.cells, super.key});

  final List<int> flex;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < cells.length; i++)
        Expanded(
          flex: flex[i],
          child: Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 12),
            child: cells[i],
          ),
        ),
    ],
  );
}

final class InventoryListHeader extends StatelessWidget {
  const InventoryListHeader({
    required this.flex,
    required this.labels,
    this.numericColumns = const {},
    super.key,
  });

  final List<int> flex;
  final List<String> labels;
  final Set<int> numericColumns;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: InventoryColumns(
        flex: flex,
        cells: [
          for (var i = 0; i < labels.length; i++)
            Text(
              labels[i],
              textAlign: numericColumns.contains(i)
                  ? TextAlign.end
                  : TextAlign.start,
              style: InventoryListLayout.muted(context)
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}

final class InventoryListRow extends StatelessWidget {
  const InventoryListRow({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: child,
        ),
        const Divider(height: 1),
      ],
    ),
  );
}

/// Numeric cells carry their label on compact layouts, without duplicating
/// the desktop column headings or requiring horizontal scrolling.
final class InventoryValue extends StatelessWidget {
  const InventoryValue({
    required this.label,
    required this.value,
    required this.compact,
    this.emphasized = false,
    this.color,
    super.key,
  });

  final String label;
  final String value;
  final bool compact;
  final bool emphasized;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      value,
      textAlign: compact ? TextAlign.start : TextAlign.end,
      style: InventoryListLayout.number(
        context,
        emphasized: emphasized,
      )?.copyWith(color: color),
    );
    return compact
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: InventoryListLayout.muted(context)),
              const SizedBox(height: 3),
              text,
            ],
          )
        : Semantics(
            label: '$label: $value',
            excludeSemantics: true,
            child: text,
          );
  }
}

/// Keep compact metrics aligned across products even when their values have
/// different widths. The grid drops columns rather than truncating numbers.
final class InventoryCompactValues extends StatelessWidget {
  const InventoryCompactValues({required this.values, super.key});

  final List<Widget> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 16.0;
      final minimum = 120 * MediaQuery.textScalerOf(context).scale(1);
      final count = ((constraints.maxWidth + gap) / (minimum + gap))
          .floor()
          .clamp(1, 3);
      final width = (constraints.maxWidth - gap * (count - 1)) / count;
      return Wrap(
        spacing: gap,
        runSpacing: 12,
        children: [
          for (final value in values) SizedBox(width: width, child: value),
        ],
      );
    },
  );
}

/// Search and filters share one row when space permits and wrap naturally
/// when translations or accessibility text sizes require more room.
final class InventoryToolbar extends StatelessWidget {
  const InventoryToolbar({
    required this.search,
    required this.actions,
    super.key,
  });

  final Widget search;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = InventoryListLayout.wide(context, constraints.maxWidth, 900);
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: wide ? constraints.maxWidth * .34 : constraints.maxWidth,
            child: search,
          ),
          ...actions,
        ],
      );
    },
  );
}

final class InventorySearchField extends StatelessWidget {
  const InventorySearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onSubmit,
    required this.fieldKey,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;
  final Key fieldKey;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => TextField(
          key: fieldKey,
          controller: controller,
          maxLength: 120,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: hint,
            counterText: '',
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: AppLocalizations.of(context)!.inventoryClearSearch,
                    onPressed: () {
                      controller.clear();
                      onSubmit();
                    },
                    icon: const Icon(Icons.clear, size: 20),
                  ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          onChanged: onChanged,
          onSubmitted: (_) => onSubmit(),
        ),
      );
}

/// Matches the existing sales-history filter affordance and makes menus
/// recognizable as controls instead of unadorned text in a toolbar.
final class InventoryFilterButton<T> extends StatelessWidget {
  const InventoryFilterButton({
    required this.label,
    required this.tooltip,
    required this.value,
    required this.options,
    required this.onSelected,
    super.key,
  });

  final String label;
  final String tooltip;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Theme.of(context).dividerColor),
    ),
    child: PopupMenuButton<T>(
      initialValue: value,
      tooltip: tooltip,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final option in options.entries)
          PopupMenuItem<T>(value: option.key, child: Text(option.value)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label)),
            const SizedBox(width: 8),
            const Icon(Icons.expand_more, size: 18),
          ],
        ),
      ),
    ),
  );
}
