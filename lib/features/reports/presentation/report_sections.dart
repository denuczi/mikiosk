import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/charts/financial_bar_chart.dart';
import '../../../app/widgets/charts/financial_comparison_chart.dart';
import '../../../app/widgets/payment_kind_label.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/business_report.dart';

final class ReportPanel extends StatelessWidget {
  const ReportPanel({
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
    super.key,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 14),
            child,
            if (action != null) ...[
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: action),
            ],
          ],
        ),
      ),
    );
  }
}

final class ReportAmount extends StatelessWidget {
  const ReportAmount(
    this.label,
    this.amount, {
    this.prominent = false,
    this.unavailableLabel,
    this.hint,
    super.key,
  });
  final String label;
  final Money? amount;
  final bool prominent;
  final String? unavailableLabel, hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = amount;
    final text = value == null
        ? unavailableLabel ?? AppLocalizations.of(context)!.reportUnavailable
        : MoneyDisplay.of(context).formatWithCode(value);
    final style =
        (prominent && value != null
                ? theme.textTheme.headlineSmall
                : theme.textTheme.titleSmall)
            ?.copyWith(
              fontWeight: prominent ? FontWeight.w700 : FontWeight.w600,
              color: value == null
                  ? theme.colorScheme.onSurfaceVariant
                  : value.minorUnits < 0
                  ? theme.colorScheme.error
                  : null,
            );
    final caption = Text(
      label,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final number = Text(text, style: style);
    if (prominent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          caption,
          const SizedBox(height: 5),
          number,
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(14) > 18) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [caption, number],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: caption),
              const SizedBox(width: 12),
              Flexible(
                child: Align(alignment: Alignment.centerRight, child: number),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Wrap columns without fixed heights, including when text is enlarged.
final class ReportColumns extends StatelessWidget {
  const ReportColumns({required this.children, this.minimum = 300, super.key});
  final List<Widget> children;
  final double minimum;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (children.isEmpty) {
        return const SizedBox.shrink();
      }
      final scaledMinimum =
          minimum * MediaQuery.textScalerOf(context).scale(14) / 14;
      final count = ((constraints.maxWidth + 12) / (scaledMinimum + 12))
          .floor()
          .clamp(1, children.length)
          .toInt();
      final width = (constraints.maxWidth - 12 * (count - 1)) / count;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

final class ReportNotice extends StatelessWidget {
  const ReportNotice(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.child});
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
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

final class ReportOverviewMetrics extends StatelessWidget {
  const ReportOverviewMetrics(this.report, {super.key});
  final BusinessReport report;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ReportColumns(
      minimum: 205,
      children: [
        _MetricCard(
          child: ReportAmount(
            l.reportNetSalesShort,
            report.sales.netBilled,
            prominent: true,
            hint: l.reportAfterReturns,
          ),
        ),
        _MetricCard(
          child: ReportAmount(
            l.reportGrossProfit,
            report.sales.grossProfit,
            prominent: true,
            unavailableLabel: l.reportCostMissingShort,
            hint: report.sales.missingCosts == 0
                ? l.reportAfterCosts
                : '${l.reportMissingCosts}: ${report.sales.missingCosts}',
          ),
        ),
        _MetricCard(
          child: ReportAmount(
            l.expenseNet,
            report.expenses.total,
            prominent: true,
            hint: l.reportAfterReversals,
          ),
        ),
        _MetricCard(
          child: ReportAmount(
            l.reportOperatingResult,
            report.operatingResult,
            prominent: true,
            unavailableLabel: l.reportIncompleteData,
            hint: report.operatingResult == null
                ? [
                    if (report.sales.missingCosts > 0)
                      '${l.reportMissingCosts}: ${report.sales.missingCosts}',
                    if (report.expenses.unclassifiedCount > 0)
                      '${l.reportUnclassifiedCount}: ${report.expenses.unclassifiedCount}',
                  ].join(' · ')
                : l.reportAfterOperatingCosts,
          ),
        ),
      ],
    );
  }
}

final class SalesReportDetails extends StatelessWidget {
  const SalesReportDetails({
    required this.report,
    this.showHeadline = true,
    super.key,
  });
  final SalesReport report;
  final bool showHeadline;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeadline)
          ReportColumns(
            minimum: 210,
            children: [
              ReportAmount(
                l.reportNetBilled,
                report.netBilled,
                prominent: true,
              ),
              ReportAmount(
                l.reportGrossProfit,
                report.grossProfit,
                prominent: true,
                unavailableLabel: l.reportCostMissingShort,
              ),
            ],
          ),
        if (report.missingCosts > 0)
          ReportNotice(
            '${l.reportMissingCosts}: ${report.missingCosts}. ${l.reportProfitIncomplete}',
          ),
        const SizedBox(height: 14),
        FinancialComparisonChart(
          points: [
            FinancialBarPoint(l.reportBilled, report.invoiced),
            FinancialBarPoint(l.reportRefunded, report.refunded),
            FinancialBarPoint(l.reportNetTax, report.tax),
            FinancialBarPoint(l.reportRevenue, report.netRevenue),
          ],
        ),
        const SizedBox(height: 10),
        ExpansionTile(
          key: const PageStorageKey<String>('report-calculation-details'),
          tilePadding: EdgeInsets.zero,
          title: Text(l.reportCalculationDetails),
          children: [
            ReportAmount(l.reportBeforeDiscounts, report.gross),
            ReportAmount(l.reportDiscounts, report.discounts),
            ReportAmount(l.reportKnownCost, report.knownCost),
            ReportAmount(l.reportCredit, report.credit),
            if (report.missingCosts > 0)
              ReportNotice(l.reportHistoricalCostsHelp),
          ],
        ),
        Text(
          '${l.reportSaleCount}: ${report.count}  ·  ${l.reportReturnCount}: ${report.returnCount}',
        ),
      ],
    );
  }
}

final class ReportPayments extends StatelessWidget {
  const ReportPayments(this.report, {super.key});
  final SalesReport report;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final points = [
      for (final kind in PaymentKind.values)
        if ((report.payments[kind]?.minorUnits ?? 0) != 0)
          FinancialBarPoint(paymentKindLabel(l, kind), report.payments[kind]!),
    ];
    return ReportPanel(
      title: l.reportPayments,
      subtitle: l.reportPaymentScope,
      child: points.isEmpty
          ? Text(l.reportNoData)
          : FinancialComparisonChart(points: points),
    );
  }
}

final class ReportRanking extends StatelessWidget {
  const ReportRanking({required this.title, required this.entries, super.key});
  final String title;
  final List<ReportRank> entries;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ReportPanel(
      title: title,
      subtitle: l.reportRevenue,
      child: entries.isEmpty
          ? Text(l.reportNoData)
          : FinancialComparisonChart(
              points: [
                for (final e in entries)
                  FinancialBarPoint(
                    e.name.isEmpty ? l.reportNoCategory : e.name,
                    e.amount,
                  ),
              ],
            ),
    );
  }
}

final class ReportInventory extends StatelessWidget {
  const ReportInventory(
    this.report, {
    required this.onOpenInventory,
    super.key,
  });
  final InventoryReport report;
  final VoidCallback onOpenInventory;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ReportPanel(
      title: l.reportInventory,
      subtitle: l.reportInventoryScope,
      action: TextButton(
        onPressed: onOpenInventory,
        child: Text(l.inventoryTitle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportAmount(l.reportRetailValue, report.retail, prominent: true),
          const SizedBox(height: 16),
          FinancialComparisonChart(
            points: [
              FinancialBarPoint(l.reportRetailShort, report.retail),
              FinancialBarPoint(
                report.missingCosts > 0
                    ? l.reportPartialCostShort
                    : l.reportInventoryCost,
                report.knownCost,
              ),
            ],
          ),
          if (report.missingCosts > 0)
            ReportNotice(
              '${l.reportStockMissingCost}: ${report.missingCosts}. ${l.reportCostPartial}',
            ),
          const SizedBox(height: 12),
          Text('${l.reportActiveProducts}: ${report.products}'),
          Text('${l.reportUnavailableProducts}: ${report.unavailableProducts}'),
          if (report.archivedWithStock > 0)
            Text('${l.reportArchivedStock}: ${report.archivedWithStock}'),
        ],
      ),
    );
  }
}

final class ReportDebt extends StatelessWidget {
  const ReportDebt(this.debts, {required this.onOpenCustomers, super.key});
  final List<ReceivableReport> debts;
  final VoidCallback onOpenCustomers;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ReportPanel(
      title: l.reportDebt,
      subtitle: l.reportDebtScope,
      action: TextButton(
        onPressed: onOpenCustomers,
        child: Text(l.customersTitle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (debts.every((d) => d.customers == 0)) Text(l.reportNoCustomers),
          for (final d in debts) ...[
            ReportAmount(l.reportDebtShort, d.balance, prominent: true),
            const SizedBox(height: 8),
            Text('${l.reportDebtors}: ${d.debtors} / ${d.customers}'),
            const SizedBox(height: 5),
            LinearProgressIndicator(
              value: d.customers == 0 ? 0 : d.debtors / d.customers,
              minHeight: 7,
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

final class ReportExpenses extends StatelessWidget {
  const ReportExpenses(this.report, {super.key});
  final ExpenseReport report;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final points = [
      FinancialBarPoint(l.expenseNatureOperating, report.operating),
      FinancialBarPoint(l.expenseNatureInventory, report.inventory),
      FinancialBarPoint(l.expenseNatureInvestment, report.investment),
      FinancialBarPoint(l.expenseNatureOther, report.other),
      FinancialBarPoint(l.expenseNatureUnclassified, report.unclassified),
    ];
    final active = points
        .where((p) => p.amount.minorUnits != 0)
        .toList(growable: false);
    return ReportPanel(
      title: l.expenseTitle,
      subtitle: l.reportExpenseScope,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportAmount(l.expenseNet, report.total, prominent: true),
          const SizedBox(height: 16),
          if (active.isEmpty)
            Text(l.reportNoData)
          else
            FinancialComparisonChart(points: active),
          if (report.unclassifiedCount > 0)
            ReportNotice(
              '${l.reportUnclassifiedCount}: ${report.unclassifiedCount}. ${l.reportUnclassifiedHint}',
            ),
        ],
      ),
    );
  }
}

final class ReportCash extends StatelessWidget {
  const ReportCash(this.report, {super.key});
  final CashReport report;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ReportPanel(
      title: l.cashTitle,
      subtitle: l.reportCashScope,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportAmount(
            l.reportOpenCash,
            report.openExpected,
            prominent: true,
            unavailableLabel: l.reportNoOpenCash,
          ),
          const SizedBox(height: 16),
          FinancialComparisonChart(
            points: [
              FinancialBarPoint(l.reportCashSales, report.salesCash),
              FinancialBarPoint(l.reportCashDeposits, report.deposits),
              FinancialBarPoint(
                l.reportCashWithdrawals,
                report.withdrawals.times(-1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ReportAmount(l.reportCashRefunds, report.refunds),
          ReportAmount(l.reportCashDifference, report.difference),
          Text('${l.reportCashClosures}: ${report.closedCount}'),
          ReportNotice(l.reportCashMovementHint),
          if (report.closedCount > 0) ReportNotice(l.reportCashDifferenceHint),
        ],
      ),
    );
  }
}
