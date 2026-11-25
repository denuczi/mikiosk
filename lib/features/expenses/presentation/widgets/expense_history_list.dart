import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/commerce_editor_dialog.dart';
import '../../../../app/widgets/payment_kind_label.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/expense.dart';
import '../expense_labels.dart';
import 'expense_dashboard.dart';

String _date(BuildContext context, Expense expense) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(
          DateTime.fromMillisecondsSinceEpoch(
            expense.recordedAt,
            isUtc: true,
          ).toLocal(),
        );
String _state(AppLocalizations l10n, Expense expense) => expense.isReversal
    ? '${l10n.expenseReversal} #${expense.originalSequence}'
    : expense.reversed
    ? l10n.expenseReversed
    : l10n.expenseStatusActive;
String _amount(BuildContext context, Expense expense) =>
    '${expense.isReversal ? '+' : '−'} ${MoneyDisplay.of(context).formatWithCode(expense.amount)}';

/// A dense, aligned desktop ledger with a two-line fallback for narrow widths.
final class ExpenseHistoryList extends StatelessWidget {
  const ExpenseHistoryList({
    required this.expenses,
    required this.onOpen,
    super.key,
  });
  final List<Expense> expenses;
  final ValueChanged<Expense> onOpen;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ExpenseSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= 850 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: _Columns(
                    showArrow: false,
                    children: [
                      Text(l10n.expenseDescriptionShort),
                      Text(l10n.expenseCategory),
                      Text(l10n.expensePayment),
                      Text(l10n.expenseDate),
                      Text(l10n.cashAmount, textAlign: TextAlign.end),
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],
              for (final (index, expense) in expenses.indexed) ...[
                if (index > 0) const Divider(height: 1),
                InkWell(
                  key: ValueKey(('expense-row', expense.id)),
                  onTap: () => onOpen(expense),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    child: wide
                        ? _Columns(
                            children: [
                              _Description(expense: expense),
                              Text(
                                expense.category.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                paymentKindLabel(l10n, expense.payment),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _date(context, expense),
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                _amount(context, expense),
                                textAlign: TextAlign.end,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _Description(expense: expense),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Text(
                                      _amount(context, expense),
                                      textAlign: TextAlign.end,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${expense.category.name} · ${paymentKindLabel(l10n, expense.payment)} · ${_date(context, expense)}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

final class _Columns extends StatelessWidget {
  const _Columns({required this.children, this.showArrow = true});
  final List<Widget> children;
  final bool showArrow;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(width: 12),
        Expanded(flex: i == 0 ? 3 : 2, child: children[i]),
      ],
      const SizedBox(width: 12),
      if (showArrow)
        const Icon(Icons.chevron_right, size: 16)
      else
        const SizedBox(width: 16),
    ],
  );
}

final class _Description extends StatelessWidget {
  const _Description({required this.expense});
  final Expense expense;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          expense.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '#${expense.sequence} · ${_state(l10n, expense)}',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

final class ExpenseDetailsDialog extends StatelessWidget {
  const ExpenseDetailsDialog({required this.expense, super.key});
  final Expense expense;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return CommerceEditorDialog(
      title: '${l10n.expenseDetails} #${expense.sequence}',
      busy: false,
      actions: [
        if (expense.canReverse)
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.expenseReverse),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.close),
        ),
      ],
      children: [
        Text(
          _amount(context, expense),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(_state(l10n, expense)),
        const Divider(height: 28),
        _Detail(
          label: l10n.expenseDescriptionShort,
          value: expense.description,
        ),
        _Detail(label: l10n.expenseCategory, value: expense.category.name),
        _Detail(
          label: l10n.expenseNature,
          value: expenseNatureLabel(l10n, expense.nature),
        ),
        _Detail(
          label: l10n.expensePayment,
          value: paymentKindLabel(l10n, expense.payment),
        ),
        _Detail(label: l10n.expenseDate, value: _date(context, expense)),
        if (expense.reference != null)
          _Detail(label: l10n.expenseReferenceShort, value: expense.reference!),
        if (expense.cashSessionId != null)
          _Detail(label: l10n.cashDetails, value: '#${expense.cashSessionId}'),
      ],
    );
  }
}

final class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        SelectableText(value),
      ],
    ),
  );
}
