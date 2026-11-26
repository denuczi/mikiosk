import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../access/domain/access_policy.dart';
import '../../../app/providers.dart';
import '../../../app/documents/pdf_export_button.dart';
import '../../../app/documents/receipt_actions.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/customer.dart';
import 'customer_account_dialog.dart';
import 'customer_editor_dialog.dart';

final class CustomerDetailDialog extends ConsumerStatefulWidget {
  const CustomerDetailDialog({
    required this.customer,
    required this.onOpenSale,
    required this.onOpenPurchases,
    super.key,
  });
  final Customer customer;
  final Future<void> Function(BuildContext, String) onOpenSale;
  final Future<void> Function(BuildContext, Customer) onOpenPurchases;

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
    final access = ref.read(commercialAccessProvider);
    final canAddDebt =
        access.allows(AccessAction.manualCustomerDebt) ||
        (ref.read(ownerApprovalControllerProvider) != null &&
            access.canRequest(AccessAction.manualCustomerDebt));
    if (_busy ||
        _customer.archived ||
        (kind == AccountEntryKind.debt && !canAddDebt)) {
      return;
    }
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

  Future<void> _viewHistory(String? saleId) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (saleId == null) {
        await widget.onOpenPurchases(context, _customer);
      } else {
        await widget.onOpenSale(context, saleId);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final access = ref.watch(commercialAccessProvider);
    final canAddDebt =
        access.allows(AccessAction.manualCustomerDebt) ||
        (ref.watch(ownerApprovalControllerProvider) != null &&
            access.canRequest(AccessAction.manualCustomerDebt));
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
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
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
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (canAddDebt)
                                OutlinedButton.icon(
                                  onPressed: _busy || _customer.archived
                                      ? null
                                      : () => _open(AccountEntryKind.debt),
                                  icon: const Icon(Icons.add),
                                  label: Text(l10n.customerAddDebt),
                                ),
                              FilledButton(
                                onPressed:
                                    _busy ||
                                        _customer.archived ||
                                        _customer.balance.minorUnits == 0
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
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      key: const Key('customer-view-purchases'),
                      onPressed: _busy ? null : () => _viewHistory(null),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text(l10n.customerViewPurchases),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.customerHistory,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      PdfExportButton(
                        action: AccessAction.manageCustomers,
                        compact: true,
                        enabled: !_busy,
                        load: (sources, _, _) => sources.customerAccount(
                          ref.read(customerRepositoryProvider),
                          _customer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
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
                                _AccountMovement(
                                  entry: entry,
                                  customerName: details.name,
                                  date: date,
                                  onOpenSale: entry.saleId == null || _busy
                                      ? null
                                      : () => _viewHistory(entry.saleId),
                                ),
                              if (_offset > 0 ||
                                  entries.length > customerPageSize)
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
          onPressed: _busy || _customer.archived ? null : () => _open(null),
          child: Text(l10n.edit),
        ),
        FilledButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

/// Account movements are not a purchase list. Only linked movements expose a
/// sale action; manual debt and repayments retain their original meaning.
final class _AccountMovement extends StatelessWidget {
  const _AccountMovement({
    required this.entry,
    required this.customerName,
    required this.date,
    required this.onOpenSale,
  });

  final CustomerAccountEntry entry;
  final String customerName;
  final DateFormat date;
  final VoidCallback? onOpenSale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final isDebt = entry.kind == AccountEntryKind.debt;
    final title = entry.saleId != null
        ? l10n.checkoutCredit
        : isDebt
        ? l10n.customerDebtEntry
        : l10n.customerRepaymentEntry;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: entry.saleId == null
              ? null
              : Key('customer-sale-${entry.saleId}'),
          onTap: onOpenSale,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            date.format(entry.createdAt.toLocal()),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${isDebt ? '+' : '−'}${money.formatWithCode(entry.amount)}',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (entry.note != null) ...[
                  const SizedBox(height: 6),
                  Text(entry.note!, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 8),
                Text(
                  '${l10n.customerOutstanding}: ${money.formatWithCode(entry.balanceAfter)}',
                  style: theme.textTheme.bodySmall,
                ),
                if (entry.kind == AccountEntryKind.repayment &&
                    entry.id != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: ReceiptPreviewButton(
                      load: (context, settings) =>
                          loadRepaymentReceipt(context, entry, customerName),
                    ),
                  ),
                if (entry.saleId != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onOpenSale,
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: Text(l10n.customerViewSale),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
