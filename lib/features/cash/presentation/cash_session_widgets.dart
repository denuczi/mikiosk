import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/cash_session.dart';

String formatCashDate(BuildContext context, int timestamp) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(
          DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal(),
        );

/// A Material surface keeps ink and focus feedback visible for history rows.
final class CashPanel extends StatelessWidget {
  const CashPanel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Theme.of(context).dividerColor),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// All amounts retain the session currency, including historical closings.
final class CashAmountLine extends StatelessWidget {
  const CashAmountLine({
    required this.label,
    required this.amount,
    this.emphasize = false,
    this.color,
    super.key,
  });
  final String label;
  final Money amount;
  final bool emphasize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Text(
      label,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final value = Text(
      MoneyDisplay.of(context).formatWithCode(amount),
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
        color: color,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          if (constraints.maxWidth < 270 * scale) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, const SizedBox(height: 3), value],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: name),
              const SizedBox(width: 12),
              Flexible(
                child: Align(alignment: Alignment.centerRight, child: value),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _differenceLabel(AppLocalizations l10n, Money? difference) {
  if (difference == null) {
    return l10n.cashDifference;
  }
  if (difference.minorUnits < 0) {
    return l10n.cashShortage;
  }
  if (difference.minorUnits > 0) {
    return l10n.cashSurplus;
  }
  return l10n.cashBalanced;
}

Color _differenceColor(BuildContext context, Money? difference) {
  final colors = Theme.of(context).colorScheme;
  return (difference?.minorUnits ?? 0) < 0 ? colors.error : colors.onSurface;
}

/// Separates cash that must be counted from sales that do not affect the drawer.
final class CashSessionSummary extends StatelessWidget {
  const CashSessionSummary({required this.session, super.key});
  final CashSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final difference = session.difference;
    final cash = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.cashExpected,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          money.formatWithCode(session.expected),
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (session.isOpen) ...[
          const SizedBox(height: 8),
          Text(
            l10n.cashExpectedHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (!session.isOpen) ...[
          const SizedBox(height: 12),
          if (session.counted case final counted?)
            CashAmountLine(label: l10n.cashCounted, amount: counted),
          if (difference != null)
            CashAmountLine(
              label: _differenceLabel(l10n, difference),
              amount: difference,
              emphasize: true,
              color: _differenceColor(context, difference),
            ),
          if (session.closedAt case final closedAt?)
            Text(
              '${l10n.cashClosedAt}: ${formatCashDate(context, closedAt)}',
              style: theme.textTheme.bodySmall,
            ),
          if (session.closingNote case final note?)
            if (note.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(l10n.cashClosingNote, style: theme.textTheme.labelLarge),
              Text(note),
            ],
        ],
      ],
    );
    final breakdown = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.cashComposition,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        CashAmountLine(label: l10n.cashOpening, amount: session.opening),
        CashAmountLine(label: l10n.cashSales, amount: session.cashSales),
        CashAmountLine(label: l10n.cashDeposit, amount: session.deposits),
        CashAmountLine(
          label: l10n.cashAllOutflows,
          amount: Money(0, session.currency) - session.withdrawals,
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth < 720 * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [cash, const Divider(height: 28), breakdown],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cash),
            const SizedBox(width: 28),
            Expanded(child: breakdown),
          ],
        );
      },
    );
  }
}

/// Sales settled without changing the physical cash balance.
final class CashNonCashSummary extends StatelessWidget {
  const CashNonCashSummary({required this.session, super.key});
  final CashSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.cashNonCashActivity,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.cashNonCashHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final items = [
              CashAmountLine(
                label: l10n.cashNonCash,
                amount: session.nonCashSales,
              ),
              CashAmountLine(
                label: l10n.cashCredit,
                amount: session.creditSales,
              ),
            ];
            if (constraints.maxWidth <
                720 * (MediaQuery.textScalerOf(context).scale(14) / 14)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: items,
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: items[0]),
                const SizedBox(width: 28),
                Expanded(child: items[1]),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Compact history entry with an explicit reconciliation status, not color alone.
final class CashClosureRow extends StatelessWidget {
  const CashClosureRow({required this.session, required this.onTap, super.key});
  final CashSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final difference = session.difference;
    final counted = session.counted;
    final closedAt = session.closedAt;
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '#${session.id}',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (closedAt != null)
          Text(
            '${l10n.cashClosedAt}: ${formatCashDate(context, closedAt)}',
            style: theme.textTheme.bodySmall,
          ),
        Text(
          '${l10n.cashOpenedAt}: ${formatCashDate(context, session.openedAt)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    Widget metric(String label, Money? amount, {Color? color}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          amount == null ? '—' : money.formatWithCode(amount),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
    final expected = metric(l10n.cashExpected, session.expected);
    final actual = metric(l10n.cashCounted, counted);
    final status = metric(
      _differenceLabel(l10n, difference),
      difference,
      color: _differenceColor(context, difference),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (constraints.maxWidth < 820 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: identity),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                  const SizedBox(height: 10),
                  CashAmountLine(
                    label: l10n.cashExpected,
                    amount: session.expected,
                  ),
                  if (counted != null)
                    CashAmountLine(label: l10n.cashCounted, amount: counted),
                  if (difference != null)
                    CashAmountLine(
                      label: _differenceLabel(l10n, difference),
                      amount: difference,
                      emphasize: true,
                      color: _differenceColor(context, difference),
                    ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 2, child: identity),
                const SizedBox(width: 14),
                Expanded(child: expected),
                const SizedBox(width: 14),
                Expanded(child: actual),
                const SizedBox(width: 14),
                Expanded(child: status),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded),
              ],
            );
          },
        ),
      ),
    );
  }
}
