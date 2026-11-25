import 'package:material_ui/material_ui.dart';

import '../../../core/presentation/money_display.dart';
import 'financial_bar_chart.dart';

/// Horizontal comparison for a single currency. Negative values extend left
/// of zero; the exact text is always present, including zero and large values.
final class FinancialComparisonChart extends StatelessWidget {
  const FinancialComparisonChart({required this.points, super.key});

  final List<FinancialBarPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }
    if (points.any((p) => p.amount.currency != points.first.amount.currency)) {
      throw ArgumentError('A financial comparison requires a single currency');
    }
    final theme = Theme.of(context);
    final display = MoneyDisplay.of(context);
    final values = points.map((p) => BigInt.from(p.amount.minorUnits)).toList();
    final peak = values.fold(
      BigInt.zero,
      (best, n) => n.abs() > best ? n.abs() : best,
    );
    final signed = values.any((n) => n.isNegative);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < points.length; i++) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final label = Text(
                points[i].label,
                style: theme.textTheme.bodyMedium,
              );
              final amount = Text(
                display.formatWithCode(points[i].amount),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: values[i].isNegative ? theme.colorScheme.error : null,
                ),
              );
              if (constraints.maxWidth < 260 ||
                  MediaQuery.textScalerOf(context).scale(14) > 18) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [label, amount],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: label),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: amount,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 5),
          ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final extent =
                    (signed ? width / 2 : width) *
                    (peak == BigInt.zero
                        ? 0.0
                        : values[i].abs().toDouble() / peak.toDouble());
                return Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      if (signed)
                        Positioned(
                          left: width / 2,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 1,
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      Positioned(
                        left: signed
                            ? (values[i].isNegative
                                  ? width / 2 - extent
                                  : width / 2)
                            : 0,
                        top: 0,
                        bottom: 0,
                        width: extent,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: values[i].isNegative
                                ? theme.colorScheme.error
                                : theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (i != points.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}
