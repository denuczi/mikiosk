import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/checkout_attempt.dart';
import '../../domain/sale_payments.dart';
import '../../domain/sale_quote.dart';
import '../../domain/sales_repository.dart';
import 'payment_kind_label.dart';
import 'payment_plan_editor.dart';

/// The UI never calls the one-shot finalizer. Persist a plan before asking for
/// money, confirm one payment at a time, and recover the same plan after a crash.
final class CheckoutDialog extends StatefulWidget {
  const CheckoutDialog({
    required this.storeId,
    required this.sales,
    required this.checkout,
    super.key,
  });

  final String storeId;
  final SalesRepository sales;
  final CheckoutRepository checkout;

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

final class _CheckoutDialogState extends State<CheckoutDialog> {
  SaleQuote? _quote;
  CheckoutAttempt? _attempt;
  RecordedSale? _sale;
  bool _busy = true;
  bool _failed = false;
  bool _replacing = false;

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
        return;
      }
      if (previous != null) {
        final sale = await widget.sales.find(widget.storeId, previous.id);
        if (!mounted) return;
        if (sale != null) {
          _sale = sale;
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
    });
    try {
      await action();
    } on Object {
      if (mounted) _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _prepare(List<PaymentInput> payments) {
    if (_busy || _failed || _quote == null) return;
    unawaited(
      _run(() async {
        final attempt = await widget.checkout.begin(_quote!, payments);
        if (mounted) _attempt = attempt;
      }),
    );
  }

  void _confirm() {
    final attempt = _attempt;
    if (_busy || _failed || attempt == null || attempt.isFullyConfirmed) return;
    unawaited(
      _run(() async {
        final updated = await widget.checkout.confirmPayment(
          widget.storeId,
          attempt.id,
          attempt.confirmedCount,
        );
        if (mounted) _attempt = updated;
      }),
    );
  }

  void _complete() {
    final attempt = _attempt;
    if (_busy || _failed || attempt == null || !attempt.isFullyConfirmed) {
      return;
    }
    unawaited(
      _run(() async {
        final sale = await widget.checkout.complete(widget.storeId, attempt.id);
        if (mounted) _sale = sale;
      }),
    );
  }

  Money _unconfirmedTotal(CheckoutAttempt attempt) {
    var remaining = attempt.quote.header.total;
    for (final payment in attempt.payments.take(attempt.confirmedCount)) {
      remaining = remaining - payment.applied;
    }
    return remaining;
  }

  Future<void> _startReplacement() async {
    if (_busy || _failed || _attempt == null) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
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
    );
    if (confirmed == true && mounted && !_busy) {
      setState(() => _replacing = true);
    }
  }

  void _replace(List<PaymentInput> inputs) {
    final attempt = _attempt;
    if (_busy || _failed || attempt == null || !_replacing) return;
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
        }
      }),
    );
  }

  Future<void> _abandon() async {
    final attempt = _attempt;
    if (_busy || _failed || attempt == null || attempt.confirmedCount != 0) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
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
    );
    if (confirmed != true || !mounted || _busy) return;
    await _run(() => widget.checkout.abandonUnpaid(widget.storeId, attempt.id));
    if (mounted && !_failed) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final theme = Theme.of(context);
    final attempt = _attempt;
    final sale = _sale;
    final quote = sale?.quote ?? attempt?.quote ?? _quote;
    return PopScope<void>(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          sale != null ? l10n.checkoutRegistered : l10n.checkoutStart,
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (quote != null) ...[
                Text(l10n.paymentTotal, style: theme.textTheme.bodyMedium),
                Text(
                  '${money.format(quote.header.total)} ${quote.header.currency.code}',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_failed) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.checkoutFailed,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy ? null : _load,
                  child: Text(l10n.retry),
                ),
              ] else if (sale != null) ...[
                SelectableText(sale.id),
                for (final payment in sale.payments)
                  _PaymentSummary(payment: payment),
                Text(l10n.checkoutLocalNotice),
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
                Text(l10n.checkoutConfirmHint),
                const SizedBox(height: 12),
                for (
                  var index = 0;
                  index < attempt.payments.length;
                  index++
                ) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        index < attempt.confirmedCount
                            ? Icons.check_circle_outline
                            : Icons.radio_button_unchecked,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PaymentSummary(
                          payment: attempt.payments[index],
                        ),
                      ),
                    ],
                  ),
                  if (index == attempt.confirmedCount) ...[
                    FilledButton(
                      key: const Key('checkout-confirm-payment'),
                      onPressed: _busy ? null : _confirm,
                      child: Text(
                        attempt.payments[index].kind == PaymentKind.cash
                            ? l10n.checkoutConfirmCash
                            : l10n.checkoutConfirmPayment,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (attempt.isFullyConfirmed)
                  FilledButton(
                    key: const Key('checkout-complete'),
                    onPressed: _busy ? null : _complete,
                    child: Text(l10n.checkoutFinalize),
                  ),
                if (attempt.confirmedCount > 0 && !attempt.isFullyConfirmed)
                  TextButton(
                    onPressed: _busy ? null : _startReplacement,
                    child: Text(l10n.checkoutReplace),
                  ),
                if (attempt.confirmedCount == 0)
                  TextButton(
                    onPressed: _busy ? null : _abandon,
                    child: Text(l10n.checkoutAbandon),
                  ),
              ] else if (quote != null)
                PaymentPlanEditor(
                  key: ObjectKey(quote),
                  total: quote.header.total,
                  busy: _busy,
                  onPrepare: _prepare,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(sale != null ? l10n.checkoutNewSale : l10n.close),
          ),
        ],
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
