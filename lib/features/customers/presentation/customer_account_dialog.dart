import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/customer.dart';

/// Manual debt and repayment records do not create sales or cash movements.
final class CustomerAccountDialog extends ConsumerStatefulWidget {
  const CustomerAccountDialog({
    required this.customer,
    required this.kind,
    super.key,
  });
  final Customer customer;
  final AccountEntryKind kind;

  @override
  ConsumerState<CustomerAccountDialog> createState() =>
      _CustomerAccountDialogState();
}

final class _CustomerAccountDialogState
    extends ConsumerState<CustomerAccountDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final currency = widget.customer.balance.currency;
      final amount = Money.fromDecimal(
        money.canonicalPrice(_amount.text, currency),
        currency,
      );
      CustomerBalancePolicy.apply(widget.customer.balance, amount, widget.kind);
      final saved = await ref
          .read(customerRepositoryProvider)
          .postEntry(widget.customer, widget.kind, amount, note: _note.text);
      if (mounted) Navigator.pop(context, saved);
    } on FormatException {
      if (mounted) setState(() => _error = l10n.customerInvalidAmount);
    } on RangeError {
      if (mounted) setState(() => _error = l10n.customerInvalidAmount);
    } on Object {
      if (mounted) setState(() => _error = l10n.customerSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(
          widget.kind == AccountEntryKind.debt
              ? l10n.customerAddDebt
              : l10n.customerRecordRepayment,
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.customer.details.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  '${l10n.customerOutstanding}: ${money.format(widget.customer.balance)}',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _amount,
                  autofocus: true,
                  enabled: !_busy,
                  maxLength: 32,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.customerAmount,
                    counterText: '',
                    suffixText: widget.customer.balance.currency.code,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _note,
                  enabled: !_busy,
                  maxLength: 240,
                  decoration: InputDecoration(
                    labelText: l10n.customerNote,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.customerAccountNotice,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(l10n.customerSave),
          ),
        ],
      ),
    );
  }
}
