import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/charts/financial_bar_chart.dart';
import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/expense.dart';
import '../expense_labels.dart';

final class ExpenseSurface extends StatelessWidget {
  const ExpenseSurface({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    );
  }
}

final class ExpenseSummaryPanel extends StatelessWidget {
  const ExpenseSummaryPanel({required this.summary, super.key});
  final ExpenseSummary summary;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final display = MoneyDisplay.of(context);
    return ExpenseSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final net = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.expenseNet, style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                display.formatWithCode(summary.net),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(l10n.expenseSummaryScope, style: theme.textTheme.bodySmall),
            ],
          );
          final metrics = Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _Metric(label: l10n.expenseGross, amount: summary.gross),
              _Metric(label: l10n.expenseRefunds, amount: summary.refunds),
              _Metric(label: l10n.expenseCashGross, amount: summary.cashGross),
            ],
          );
          return constraints.maxWidth >= 830 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 18
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: net),
                    const SizedBox(width: 20),
                    Flexible(flex: 2, child: metrics),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [net, const Divider(height: 28), metrics],
                );
        },
      ),
    );
  }
}

final class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.amount});
  final String label;
  final Money amount;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      Text(
        MoneyDisplay.of(context).formatWithCode(amount),
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    ],
  );
}

final class ExpenseCategoryDistribution extends StatelessWidget {
  const ExpenseCategoryDistribution({required this.categories, super.key});
  final List<ExpenseCategoryTotal> categories;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final display = MoneyDisplay.of(context);
    final scale = categories.fold<double>(
      1,
      (maximum, c) =>
          math.max(maximum, BigInt.from(c.net.minorUnits).abs().toDouble()),
    );
    return ExpenseSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.expenseTopCategories,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(l10n.expenseSummaryScope, style: theme.textTheme.bodySmall),
          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(l10n.expenseNoResults),
            ),
          for (final category in categories) ...[
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(category.name, style: theme.textTheme.bodyMedium),
                Text(
                  display.formatWithCode(category.net),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:
                    BigInt.from(category.net.minorUnits).abs().toDouble() /
                    scale,
                minHeight: 7,
                color: category.net.minorUnits < 0
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final class ExpenseTrendPanel extends StatelessWidget {
  const ExpenseTrendPanel({
    required this.future,
    required this.period,
    required this.currency,
    required this.onPeriod,
    required this.onBucket,
    required this.onRetry,
    super.key,
  });
  final Future<List<ExpenseBucket>> future;
  final ExpenseTrendPeriod period;
  final Currency currency;
  final ValueChanged<ExpenseTrendPeriod> onPeriod;
  final ValueChanged<ExpenseBucket> onBucket;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final labels = {
      ExpenseTrendPeriod.threeMonths: l10n.expenseTrend3,
      ExpenseTrendPeriod.sixMonths: l10n.expenseTrend6,
      ExpenseTrendPeriod.year: l10n.expenseTrend12,
      ExpenseTrendPeriod.allYears: l10n.expenseTrendAll,
    };
    final date = period == ExpenseTrendPeriod.allYears
        ? DateFormat.y(Localizations.localeOf(context).toString())
        : DateFormat('MMM yy', Localizations.localeOf(context).toString());
    return ExpenseSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.expenseTrend,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${currency.code} · ${l10n.expenseTrendScope}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in labels.entries)
                    ChoiceChip(
                      key: ValueKey(e.key),
                      label: Text(e.value),
                      selected: period == e.key,
                      onSelected: (_) => onPeriod(e.key),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<ExpenseBucket>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 206,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: onRetry,
                    child: Text(expenseReadError(l10n, snapshot.error!)),
                  ),
                );
              }
              final buckets = snapshot.requireData;
              if (buckets.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Center(child: Text(l10n.expenseNoResults)),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FinancialBarChart(
                    points: [
                      for (final b in buckets)
                        FinancialBarPoint(date.format(b.start), b.net),
                    ],
                    valuesLabel: l10n.expenseChartValues,
                    onSelected: (index) => onBucket(buckets[index]),
                  ),
                  if (period != ExpenseTrendPeriod.allYears &&
                      buckets.length >= 2) ...[
                    const Divider(),
                    Wrap(
                      spacing: 24,
                      runSpacing: 10,
                      children: [
                        _Metric(
                          label: l10n.expenseCurrentMonth,
                          amount: buckets.last.net,
                        ),
                        _Metric(
                          label: l10n.expensePreviousMonth,
                          amount: buckets[buckets.length - 2].net,
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
