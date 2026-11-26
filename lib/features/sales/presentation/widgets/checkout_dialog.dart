import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../access/domain/commercial_access.dart';
import '../../domain/sale_discount_approval.dart';
import '../../domain/sale_customer.dart';
import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../customers/domain/customer.dart';
import '../../domain/checkout_attempt.dart';
import 'checkout_customer_picker.dart';
import '../../domain/sale_payments.dart';
import '../../domain/sale_quote.dart';
import '../../domain/sales_repository.dart';
import 'payment_kind_label.dart';
import 'payment_plan_editor.dart';

/// Persist the payment plan before collecting money. Confirm each received
/// payment and finalize automatically after the last durable confirmation.
final class CheckoutDialog extends StatefulWidget {
  const CheckoutDialog({
    required this.storeId,
    required this.sales,
    required this.checkout,
    this.customers,
    this.discountApprovalPrompt,
    this.onCompleted,
    super.key,
  });

  final String storeId;
  final SalesRepository sales;
  final CheckoutRepository checkout;
  final CustomerRepository? customers;
  final OwnerApprovalPrompt? discountApprovalPrompt;
  final ValueChanged<RecordedSale>? onCompleted;

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

final class _CheckoutDialogState extends State<CheckoutDialog> {
  SaleQuote? _quote;
  CheckoutAttempt? _attempt;
  RecordedSale? _completed;
  bool _recovering = false;
  bool _busy = true;
  bool _promptOpen = false;
  bool _failed = false;
  bool _stockFailed = false;
  bool _cashClosed = false;
  bool _cashCapacity = false;
  bool _returnPending = false;
  bool _replacing = false;
  Customer? _customer;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final previous = _attempt;
    await _run(() async {
      final pending = await widget.checkout.pending(widget.storeId);
      if (!mounted) return;
      if (pending != null) {
        if (previous != null &&
            previous.id != pending.id &&
            previous.id != pending.replacesId) {
          throw const CheckoutException(CheckoutFailure.pendingCheckout);
        }
        _attempt = pending;
        _quote = null;
        _replacing = false;
        _recovering = true;
        if (pending.isFullyConfirmed) await _finish(pending);
        return;
      }
      if (previous != null) {
        final sale = await widget.sales.find(widget.storeId, previous.id);
        if (!mounted) return;
        if (sale != null) {
          _completed = sale;
          return;
        }
        // Another session may have abandoned the attempt. Do not silently
        // present a new payment plan after an uncertain write.
        throw const CheckoutException(CheckoutFailure.checkoutNotFound);
      }
      final quote = await widget.sales.prepare(widget.storeId);
      if (mounted) _quote = quote;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (!mounted) return;
    setState(() {
      _busy = true;
      _failed = false;
      _stockFailed = false;
      _cashClosed = false;
      _cashCapacity = false;
      _returnPending = false;
    });
    try {
      await action();
    } on CheckoutException catch (error) {
      if (mounted) {
        _failed = true;
        _returnPending = error.reason == CheckoutFailure.pendingReturn;
        _cashClosed = error.reason == CheckoutFailure.cashSessionRequired;
        _cashCapacity = error.reason == CheckoutFailure.cashSessionCapacity;
        _stockFailed =
            error.reason == CheckoutFailure.insufficientStock &&
            _attempt == null;
      }
    } on Object {
      if (mounted) _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    final sale = _completed;
    if (mounted && !_failed && sale != null) {
      widget.onCompleted?.call(sale);
      Navigator.of(context).pop(true);
    }
  }

  Future<T?> _prompt<T>(Future<T?> Function() show) async {
    if (!mounted || _busy || _promptOpen) return null;
    _promptOpen = true;
    try {
      return await show();
    } finally {
      _promptOpen = false;
    }
  }

  Future<void> _chooseCustomer() async {
    final repository = widget.customers;
    if (_busy || _promptOpen || repository == null) return;
    final quote = _quote;
    final customer = await _prompt<Customer>(
      () => showDialog<Customer>(
        context: context,
        barrierDismissible: false,
        builder: (context) => CheckoutCustomerPicker(repository: repository),
      ),
    );
    if (mounted && !_busy && identical(_quote, quote) && customer != null) {
      setState(() => _customer = customer);
    }
  }

  void _prepareCredit(List<PaymentInput> payments, Money credit) {
    if (_customer == null) {
      unawaited(_chooseCustomer());
      return;
    }
    _prepare(payments, credit: credit);
  }

  void _prepare(List<PaymentInput> payments, {Money? credit}) {
    if (_busy || _promptOpen || _failed || _quote == null) return;
    unawaited(
      _run(() async {
        final quote = _quote!;
        final customer = _customer;
        final prompt = widget.discountApprovalPrompt;
        OperationApproval? approval;
        if (quote.hasManualDiscounts && prompt != null) {
          final l10n = AppLocalizations.of(context)!;
          final money = MoneyDisplay.of(context);
          final settled = PaymentEngine.settle(
            payableTotal(quote.header.total, credit),
            payments,
          );
          approval = await prompt(
            saleDiscountApproval(
              quote,
              settled,
              customerId: customer?.id,
              creditMinor: credit?.minorUnits ?? 0,
            ),
            '${l10n.accessDiscountApproval}\n${l10n.orderDiscount}: ${money.formatWithCode(quote.header.orderDiscount)}\n${l10n.salesLineDiscount}: ${money.formatWithCode(quote.header.lineDiscount)}\n${l10n.paymentTotal}: ${money.formatWithCode(quote.header.total)}${customer == null ? '' : '\n${l10n.checkoutCustomer}: ${customer.details.name}'}${credit == null ? '' : '\n${l10n.checkoutCreditDue}: ${money.formatWithCode(credit)}'}',
          );
          if (!mounted || approval == null) return;
        }
        final attempt = await widget.checkout.begin(
          quote,
          payments,
          customerId: customer?.id,
          credit: credit,
          approval: approval,
        );
        if (!mounted) return;
        _attempt = attempt;
        _recovering = false;
        // A zero-total sale has no money to confirm.
        if (attempt.isFullyConfirmed) await _finish(attempt);
      }),
    );
  }

  void _confirm() {
    final attempt = _attempt;
    if (_busy ||
        _promptOpen ||
        _failed ||
        attempt == null ||
        attempt.isFullyConfirmed) {
      return;
    }
    unawaited(
      _run(() async {
        final updated = await widget.checkout.confirmPayment(
          widget.storeId,
          attempt.id,
          attempt.confirmedCount,
        );
        if (!mounted) return;
        _attempt = updated;
        if (updated.isFullyConfirmed) await _finish(updated);
      }),
    );
  }

  Future<void> _finish(CheckoutAttempt attempt) async {
    // Confirmation and finalization are intentionally separate durable writes.
    // If finalization fails, recovery retries it without confirming money again.
    final sale = await widget.checkout.complete(widget.storeId, attempt.id);
    if (mounted) _completed = sale;
  }

  Money _unconfirmedTotal(CheckoutAttempt attempt) {
    var remaining = attempt.payable;
    for (final payment in attempt.payments.take(attempt.confirmedCount)) {
      remaining = remaining - payment.applied;
    }
    return remaining;
  }

  Future<void> _startReplacement() async {
    final attempt = _attempt;
    if (_busy || _promptOpen || _failed || attempt == null) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _prompt<bool>(
      () => showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.checkoutReplace),
          content: Text(l10n.checkoutReplaceHint),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.checkoutRemainingUnpaid),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true &&
        mounted &&
        !_busy &&
        identical(_attempt, attempt)) {
      setState(() => _replacing = true);
    }
  }

  void _replace(List<PaymentInput> inputs) {
    final attempt = _attempt;
    if (_busy || _promptOpen || _failed || attempt == null || !_replacing) {
      return;
    }
    unawaited(
      _run(() async {
        final replacement = await widget.checkout.replaceRemaining(
          widget.storeId,
          attempt.id,
          attempt.confirmedCount,
          inputs,
        );
        if (mounted) {
          _attempt = replacement;
          _replacing = false;
          _recovering = false;
        }
      }),
    );
  }

  Future<void> _abandon() async {
    final attempt = _attempt;
    if (_busy ||
        _promptOpen ||
        _failed ||
        attempt == null ||
        attempt.confirmedCount != 0) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _prompt<bool>(
      () => showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.checkoutAbandon),
          content: Text(l10n.checkoutAbandonHint),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.checkoutNoMoney),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true ||
        !mounted ||
        _busy ||
        !identical(_attempt, attempt)) {
      return;
    }
    await _run(() => widget.checkout.abandonUnpaid(widget.storeId, attempt.id));
    if (mounted && !_failed) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final theme = Theme.of(context);
    final attempt = _attempt;
    final quote = attempt?.quote ?? _quote;
    final linkedCustomer = attempt?.customer;
    return PopScope<bool>(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Expanded(child: Text(l10n.checkoutStart)),
            IconButton(
              tooltip: l10n.close,
              onPressed: _busy ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        content: SizedBox(
          width: 640,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (quote != null) ...[
                Text(
                  '${l10n.paymentTotal} · ${quote.header.currency.code}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  money.format(quote.header.total),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (attempt == null &&
                    quote.hasManualDiscounts &&
                    widget.discountApprovalPrompt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.accessDiscountApproval,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
              ],
              if (linkedCustomer != null) ...[
                Text('${l10n.checkoutCustomer}: ${linkedCustomer.name}'),
                if (linkedCustomer.credit.minorUnits > 0)
                  Text(
                    '${l10n.checkoutCreditDue}: ${money.format(linkedCustomer.credit)}',
                  ),
                const SizedBox(height: 12),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_failed) ...[
                const SizedBox(height: 12),
                Text(
                  _returnPending
                      ? l10n.returnPendingOther
                      : _cashClosed
                      ? l10n.cashRequiredForSale
                      : _cashCapacity
                      ? l10n.cashCapacity
                      : _stockFailed
                      ? l10n.insufficientStock
                      : l10n.checkoutFailed,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy ? null : _load,
                  child: Text(l10n.retry),
                ),
              ] else if (_replacing && attempt != null) ...[
                Text(
                  '${l10n.paymentRemaining}: ${money.format(_unconfirmedTotal(attempt))}',
                ),
                PaymentPlanEditor(
                  key: ValueKey('replacement-${attempt.id}'),
                  total: _unconfirmedTotal(attempt),
                  busy: _busy,
                  allowCash: !attempt.payments
                      .take(attempt.confirmedCount)
                      .any((payment) => payment.kind == PaymentKind.cash),
                  maxPayments:
                      PaymentEngine.maxPayments - attempt.confirmedCount,
                  onPrepare: _replace,
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _replacing = false),
                  child: Text(l10n.cancel),
                ),
              ] else if (attempt != null) ...[
                if (_recovering && !attempt.isFullyConfirmed) ...[
                  Text(l10n.checkoutReconcileHint),
                  const SizedBox(height: 12),
                ],
                if (!attempt.isFullyConfirmed) ...[
                  Text(
                    attempt.payments[attempt.confirmedCount].kind ==
                            PaymentKind.cash
                        ? l10n.checkoutCashHint
                        : l10n.checkoutConfirmHint,
                  ),
                  const SizedBox(height: 12),
                ],
                for (
                  var index = 0;
                  index < attempt.payments.length;
                  index++
                ) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _PaymentSummary(
                          payment: attempt.payments[index],
                        ),
                      ),
                      if (attempt.payments.length > 1) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            index < attempt.confirmedCount
                                ? l10n.checkoutPaymentConfirmed
                                : l10n.checkoutPaymentPending,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.labelMedium,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (index == attempt.confirmedCount) ...[
                    FilledButton(
                      key: const Key('checkout-confirm-payment'),
                      onPressed: _busy ? null : _confirm,
                      child: Text(
                        index == attempt.payments.length - 1
                            ? l10n.checkoutConfirmAndRegister
                            : l10n.checkoutConfirmPayment,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (attempt.confirmedCount > 0 && !attempt.isFullyConfirmed)
                  TextButton(
                    onPressed: _busy ? null : _startReplacement,
                    child: Text(l10n.checkoutReplace),
                  ),
                if (attempt.confirmedCount == 0 && !attempt.isFullyConfirmed)
                  TextButton(
                    onPressed: _busy ? null : _abandon,
                    child: Text(l10n.checkoutAbandon),
                  ),
              ] else if (quote != null) ...[
                if (widget.customers != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _chooseCustomer,
                          icon: const Icon(Icons.person_outline),
                          label: Text(
                            _customer?.details.name ??
                                l10n.checkoutChooseCustomer,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (_customer != null)
                        IconButton(
                          tooltip: l10n.checkoutRemoveCustomer,
                          onPressed: _busy
                              ? null
                              : () => setState(() => _customer = null),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                PaymentPlanEditor(
                  key: ObjectKey(quote),
                  total: quote.header.total,
                  busy: _busy,
                  onPrepare: _prepare,
                  onCredit: widget.customers == null ? null : _prepareCredit,
                  hasCustomer: _customer != null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary({required this.payment});

  final RecordedPayment payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${paymentKindLabel(l10n, payment.kind)} · ${money.format(payment.applied)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (payment.kind == PaymentKind.cash) ...[
            Text('${l10n.paymentReceived}: ${money.format(payment.received)}'),
            Text('${l10n.paymentChange}: ${money.format(payment.change)}'),
          ],
          if (payment.reference != null) Text(payment.reference!),
        ],
      ),
    );
  }
}
