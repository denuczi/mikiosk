import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_return.dart';
import '../../domain/sale_payments.dart';
import 'payment_kind_label.dart';

/// Read-only review of the persisted/previewed allocation, with a separate
/// callback for the operator's explicit refund confirmation.
final class SaleReturnReview extends StatelessWidget {
  const SaleReturnReview({
    required this.plan,
    required this.prepared,
    required this.confirmed,
    required this.onConfirmed,
    super.key,
  });
  final SaleReturnPlan plan;
  final bool prepared, confirmed;
  final ValueChanged<bool?>? onConfirmed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.returnTotal,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  money.formatWithCode(plan.total),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (plan.tenders.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text(
                    l10n.returnPaymentHeading,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  for (final tender in plan.tenders)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ReturnValueRow(
                        label: paymentKindLabel(l10n, tender.kind),
                        value: money.formatWithCode(
                          Money(tender.minor, plan.currency),
                        ),
                      ),
                    ),
                  if (plan.cashSessionId != null)
                    Text(
                      '${l10n.returnCashSession} #${plan.cashSessionId}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (plan.tenders.length > 1) ...[
                    const SizedBox(height: 6),
                    Text(
                      l10n.returnPaymentOrder,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (prepared) ...[
          const SizedBox(height: 16),
          _RefundNotice(
            plan: plan,
            confirmed: confirmed,
            onConfirmed: onConfirmed,
          ),
        ] else if (plan.tenders.any(
          (tender) => tender.kind != PaymentKind.cash,
        )) ...[
          const SizedBox(height: 12),
          Text(l10n.returnExternalHint, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: 20),
        Text(
          '${l10n.returnSelectedLines} (${plan.lines.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

final class _RefundNotice extends StatelessWidget {
  const _RefundNotice({
    required this.plan,
    required this.confirmed,
    required this.onConfirmed,
  });
  final SaleReturnPlan plan;
  final bool confirmed;
  final ValueChanged<bool?>? onConfirmed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final external = plan.tenders.any(
      (tender) => tender.kind != PaymentKind.cash,
    );
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.returnConfirmationHeading,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.returnPreparedHelp, style: theme.textTheme.bodyMedium),
            if (external) ...[
              const SizedBox(height: 8),
              Text(l10n.returnExternalHint, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: confirmed,
              onChanged: onConfirmed,
              title: Text(l10n.returnConfirmPaid),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keep values aligned to the trailing edge while allowing both columns to wrap.
/// On very narrow layouts, use a stacked row rather than truncating money.
final class ReturnValueRow extends StatelessWidget {
  const ReturnValueRow({
    required this.label,
    required this.value,
    this.subtitle,
    super.key,
  });
  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = subtitle;
    final leading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.titleSmall),
        if (detail != null) ...[
          const SizedBox(height: 4),
          Text(
            detail,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    final amount = Text(
      value,
      textAlign: TextAlign.end,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <
            330 * MediaQuery.textScalerOf(context).scale(1)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [leading, const SizedBox(height: 6), amount],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: leading),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: amount),
          ],
        );
      },
    );
  }
}
