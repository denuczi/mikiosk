import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../app/widgets/payment_kind_label.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/expense.dart';
import 'expense_categories_dialog.dart';
import 'expense_labels.dart';

final class ExpenseEditor extends StatefulWidget {
  const ExpenseEditor({
    required this.repository,
    required this.currency,
    required this.categories,
    required this.cash,
    this.original,
    super.key,
  });
  final ExpenseRepository repository;
  final Currency currency;
  final List<ExpenseCategory> categories;
  final ExpenseCashContext cash;
  final Expense? original;

  @override
  State<ExpenseEditor> createState() => _ExpenseEditorState();
}

final class _ExpenseEditorState extends State<ExpenseEditor> {
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  late final _id = widget.repository.newId();
  int? _category;
  late List<ExpenseCategory> _categories = widget.categories;
  int _categoryVersion = 0;
  PaymentKind? _payment;
  bool _confirmed = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _manageCategories() async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExpenseCategoriesDialog(
        repository: widget.repository,
        categories: _categories,
      ),
    );
    if (!mounted) {
      return;
    }
    try {
      final categories = await widget.repository.categories();
      if (!mounted) {
        return;
      }
      setState(() {
        _categories = categories;
        final active = categories
            .where((c) => !c.archived)
            .toList(growable: false);
        if (!active.any((c) => c.id == _category)) {
          _category = active.length == 1 ? active.single.id : null;
        }
        _categoryVersion++;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = expenseError(l10n, error));
      }
    }
  }

  Future<void> _save() async {
    if (_busy) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final original = widget.original;
    final payment = original?.payment ?? _payment;
    if (payment == null ||
        (original == null && _category == null) ||
        _description.text.trim().isEmpty ||
        (original != null && !_confirmed)) {
      setState(() => _error = l10n.expenseInvalid);
      return;
    }
    final sessionId = payment == PaymentKind.cash
        ? widget.cash.sessionId
        : null;
    Money? amount;
    if (original == null) {
      try {
        amount = Money.fromDecimal(
          MoneyDisplay.of(context)
              .canonicalPrice(_amount.text, widget.currency),
          widget.currency,
        );
        if (amount.minorUnits <= 0) {
          throw const FormatException('Nonpositive amount');
        }
      } on FormatException {
        setState(() => _error = l10n.cashInvalidAmount);
        return;
      } on RangeError {
        setState(() => _error = l10n.cashInvalidAmount);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (original == null) {
        await widget.repository.record(
          ExpenseInput(
            id: _id,
            categoryId: _category!,
            description: _description.text,
            amount: amount!,
            payment: payment,
            reference: _reference.text,
            cashSessionId: sessionId,
          ),
        );
      } else {
        await widget.repository.reverse(
          original,
          _id,
          _description.text,
          sessionId,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = expenseError(l10n, error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final original = widget.original;
    final payment = original?.payment ?? _payment;
    final currency = original?.amount.currency ?? widget.currency;
    final cash = widget.cash;
    final available = cash.available;
    final cashBlocked =
        payment == PaymentKind.cash &&
        (available == null ||
            available.currency != currency ||
            cash.pendingCheckout);
    final title = original == null ? l10n.expenseNew : l10n.expenseReverse;
    return CommerceEditorDialog(
      title: title,
      busy: _busy,
      error: _error,
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('expense-confirm'),
          onPressed: _busy || cashBlocked ? null : _save,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(title),
        ),
      ],
      children: [
        if (original != null) ...[
          Text(
            original.description,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(MoneyDisplay.of(context).formatWithCode(original.amount)),
          const SizedBox(height: 12),
          Text(l10n.expenseReverseHint),
        ] else ...[
          Text(l10n.expensePaidHint),
          const SizedBox(height: 16),
          KeyedSubtree(
            key: ValueKey(_categoryVersion),
            child: DropdownButtonFormField<int>(
              key: const Key('expense-category'),
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.expenseCategory),
              items: [
                for (final c in _categories.where((c) => !c.archived))
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _category = value),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('expense-inline-categories'),
              onPressed: _busy ? null : _manageCategories,
              icon: const Icon(Icons.add),
              label: Text(l10n.expenseManageCategories),
            ),
          ),
          if (!_categories.any((c) => !c.archived))
            Text(l10n.expenseFirstCategory),
          const SizedBox(height: 12),
          TextField(
            key: const Key('expense-amount'),
            controller: _amount,
            enabled: !_busy,
            maxLength: 32,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '${l10n.cashAmount} (${currency.code})',
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<PaymentKind>(
            key: const Key('expense-payment'),
            initialValue: _payment,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.expensePayment),
            items: [
              for (final kind in PaymentKind.values)
                DropdownMenuItem(
                  value: kind,
                  child: Text(paymentKindLabel(l10n, kind)),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _payment = value),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          key: const Key('expense-description'),
          controller: _description,
          enabled: !_busy,
          maxLength: 240,
          decoration: InputDecoration(
            labelText: original == null
                ? l10n.expenseDescription
                : l10n.cashReason,
          ),
        ),
        if (original == null)
          TextField(
            controller: _reference,
            enabled: !_busy,
            maxLength: 120,
            decoration: InputDecoration(labelText: l10n.expenseReference),
          ),
        if (payment == PaymentKind.cash) ...[
          const SizedBox(height: 12),
          if (available == null ||
              available.currency != currency ||
              cash.pendingCheckout)
            Text(
              cash.pendingCheckout
                  ? l10n.cashPending
                  : l10n.expenseCashRequired,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else ...[
            Text(
              '${l10n.cashExpected}: ${MoneyDisplay.of(context).formatWithCode(available)}',
            ),
            Text(
              original == null
                  ? l10n.expenseCashHint
                  : l10n.expenseCashReverseHint,
            ),
          ],
        ],
        if (original != null)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmed,
            onChanged: _busy
                ? null
                : (value) => setState(() => _confirmed = value ?? false),
            title: Text(l10n.expenseRefundConfirmed),
          ),
      ],
    );
  }
}
