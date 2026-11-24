import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/customer.dart';
import 'customer_account_dialog.dart';
import 'customer_editor_dialog.dart';

final class CustomerDetailDialog extends ConsumerStatefulWidget {
  const CustomerDetailDialog({required this.customer, super.key});
  final Customer customer;

  @override
  ConsumerState<CustomerDetailDialog> createState() =>
      _CustomerDetailDialogState();
}

final class _CustomerDetailDialogState
    extends ConsumerState<CustomerDetailDialog> {
  late Customer _customer = widget.customer;
  int _offset = 0;
  bool _busy = false;

  Future<void> _open(AccountEntryKind? kind) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final saved = await showDialog<Customer>(
        context: context,
        barrierDismissible: false,
        builder: (context) => kind == null
            ? CustomerEditorDialog(customer: _customer)
            : CustomerAccountDialog(customer: _customer, kind: kind),
      );
      if (!mounted || saved == null) return;
      ref.invalidate(
        customerHistoryProvider((id: _customer.id, offset: _offset)),
      );
      ref.invalidate(customerHistoryProvider((id: _customer.id, offset: 0)));
      setState(() {
        _customer = saved;
        _offset = 0;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final details = _customer.details;
    final query = (id: _customer.id, offset: _offset);
    final history = ref.watch(customerHistoryProvider(query));
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_jm();
    return AlertDialog(
      title: Text(details.name),
      content: SizedBox(
        width: 640,
        height: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  if (details.identification != null)
                    Text(
                      '${l10n.customerIdentification}: ${details.identification}',
                    ),
                  if (details.address != null)
                    Text('${l10n.customerAddress}: ${details.address}'),
                  if (details.phone != null)
                    Text('${l10n.customerPhone}: ${details.phone}'),
                  if (details.email != null)
                    Text('${l10n.customerEmail}: ${details.email}'),
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.customerOutstanding,
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            money.format(_customer.balance),
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _open(AccountEntryKind.debt),
                                icon: const Icon(Icons.add),
                                label: Text(l10n.customerAddDebt),
                              ),
                              FilledButton(
                                onPressed:
                                    _busy || _customer.balance.minorUnits == 0
                                    ? null
                                    : () => _open(AccountEntryKind.repayment),
                                child: Text(l10n.customerRecordRepayment),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.customerHistory,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  history.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, stack) => TextButton(
                      onPressed: () =>
                          ref.invalidate(customerHistoryProvider(query)),
                      child: Text(l10n.retry),
                    ),
                    data: (entries) => entries.isEmpty
                        ? Text(l10n.customerNoHistory)
                        : Column(
                            children: [
                              for (final entry in entries.take(
                                customerPageSize,
                              ))
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    entry.kind == AccountEntryKind.debt
                                        ? l10n.customerDebtEntry
                                        : l10n.customerRepaymentEntry,
                                  ),
                                  subtitle: Text(
                                    [
                                      date.format(entry.createdAt.toLocal()),
                                      if (entry.note != null) entry.note!,
                                      '${l10n.customerOutstanding}: ${money.format(entry.balanceAfter)}',
                                    ].join('\n'),
                                  ),
                                  trailing: SizedBox(
                                    width: 110,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        '${entry.kind == AccountEntryKind.debt ? '+' : '−'}${money.format(entry.amount)}',
                                      ),
                                    ),
                                  ),
                                ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    tooltip: l10n.catalogPreviousPage,
                                    onPressed: _offset == 0
                                        ? null
                                        : () => setState(
                                            () => _offset -= customerPageSize,
                                          ),
                                    icon: const Icon(Icons.chevron_left),
                                  ),
                                  Text('${_offset ~/ customerPageSize + 1}'),
                                  IconButton(
                                    tooltip: l10n.catalogNextPage,
                                    onPressed:
                                        entries.length <= customerPageSize
                                        ? null
                                        : () => setState(
                                            () => _offset += customerPageSize,
                                          ),
                                    icon: const Icon(Icons.chevron_right),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => _open(null),
          child: Text(l10n.edit),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
