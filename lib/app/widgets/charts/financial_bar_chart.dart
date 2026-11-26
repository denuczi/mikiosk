import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';

final class FinancialBarPoint {
  const FinancialBarPoint(this.label, this.amount);
  final String label;
  final Money amount;
}

/// A renderer only. All money is calculated by the repository; conversion
/// to doubles is exclusively for pixel coordinates and approximate axis ticks.
final class FinancialBarChart extends StatelessWidget {
  const FinancialBarChart({
    required this.points,
    required this.valuesLabel,
    this.onSelected,
    super.key,
  });
  final List<FinancialBarPoint> points;
  final String valuesLabel;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final display = MoneyDisplay.of(context);
    final number = NumberFormat.compact(locale: display.locale);
    final values = points
        .map((p) => double.parse(p.amount.toDecimalString()))
        .toList(growable: false);
    final low = values.fold<double>(0, math.min);
    final high = values.fold<double>(0, math.max);
    final span = high - low;
    final minY = low < 0 ? low - span * 0.12 : 0.0;
    final maxY = high > 0 ? high + span * 0.12 : (low < 0 ? 0.0 : 1.0);
    final axisStyle =
        theme.textTheme.labelSmall ?? const TextStyle(fontSize: 11);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Monthly series must fit the viewport, including the current month.
            // Only longer historical series need horizontal scrolling.
            const axisWidth = 62.0;
            final viewport = constraints.maxWidth;
            final width = points.length <= 12
                ? viewport
                : math.max(viewport, 58.0 * points.length + axisWidth);
            final slot = math.max(1.0, (width - axisWidth) / points.length);
            final painter = TextPainter(
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            );
            var labelWidth = 0.0;
            try {
              for (final point in points) {
                painter.text = TextSpan(text: point.label, style: axisStyle);
                painter.layout();
                labelWidth = math.max(labelWidth, painter.width);
              }
            } finally {
              painter.dispose();
            }
            final stride = math.max(1, ((labelWidth + 6) / slot).ceil());
            final chart = SizedBox(
              width: width,
              height: 222,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: BarChart(
                  BarChartData(
                    minY: minY,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) =>
                          FlLine(color: theme.dividerColor, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: axisWidth,
                          minIncluded: low >= 0,
                          maxIncluded: false,
                          getTitlesWidget: (value, meta) => SideTitleWidget(
                            meta: meta,
                            space: 4,
                            fitInside: SideTitleFitInsideData.fromTitleMeta(
                              meta,
                              distanceFromEdge: 0,
                            ),
                            child: Text(
                              number.format(value),
                              style: axisStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 ||
                                index >= points.length ||
                                value != index.toDouble()) {
                              return const SizedBox.shrink();
                            }
                            // Anchor sparse labels to the newest period, not the oldest.
                            if ((points.length - 1 - index) % stride != 0) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              space: 7,
                              fitInside: SideTitleFitInsideData.fromTitleMeta(
                                meta,
                                distanceFromEdge: 0,
                              ),
                              child: Text(
                                points[index].label,
                                style: axisStyle,
                                maxLines: 1,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      touchCallback: (event, response) {
                        final index = response?.spot?.touchedBarGroupIndex;
                        if (event is FlTapUpEvent &&
                            index != null &&
                            index >= 0 &&
                            index < points.length) {
                          onSelected?.call(index);
                        }
                      },
                      touchTooltipData: BarTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipColor: (_) =>
                            theme.colorScheme.inverseSurface,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                            BarTooltipItem(
                              '${points[groupIndex].label}\n${display.formatWithCode(points[groupIndex].amount)}',
                              TextStyle(
                                color: theme.colorScheme.onInverseSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < points.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              fromY: 0,
                              toY: values[i],
                              width: math.min(26.0, slot * 0.58),
                              color: values[i] < 0
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        ),
                    ],
                  ),
                  duration: Duration.zero,
                ),
              ),
            );
            if (width <= viewport) {
              return chart;
            }
            return SingleChildScrollView(
              // Keep horizontal offsets separate from the enclosing page and
              // reset to the newest period for a new series length.
              key: PageStorageKey<String>(
                'financial-chart-horizontal-${points.length}',
              ),
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: chart,
            );
          },
        ),
        // The exact data and period navigation remain keyboard accessible and do
        // not depend on hovering a chart or hitting a zero-height bar.
        ExpansionTile(
          // ExpansionTile stores a bool in PageStorage; the enclosing page
          // and horizontal chart store double offsets under different keys.
          key: const PageStorageKey<String>('financial-chart-values'),
          title: Text(valuesLabel),
          tilePadding: EdgeInsets.zero,
          children: [
            for (var i = 0; i < points.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(points[i].label),
                subtitle: Text(display.formatWithCode(points[i].amount)),
                trailing: onSelected == null
                    ? null
                    : const Icon(Icons.chevron_right),
                onTap: onSelected == null ? null : () => onSelected!(i),
              ),
          ],
        ),
      ],
    );
  }
}
