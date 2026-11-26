import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/owner_approval_dialog.dart';
import '../../../access/domain/access_policy.dart';
import '../../../../app/providers.dart';
import '../../../../app/documents/receipt_actions.dart';
import '../../../../app/widgets/cash_access_notice.dart';
import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_payments.dart';
import '../../domain/sale_return.dart';
import 'sale_return_dialog.dart';

/// Kept separate from the immutable receipt; errors never hide the receipt.
final class SaleReturnSection extends ConsumerStatefulWidget {
  const SaleReturnSection({
    required this.repository,
    required this.saleId,
    this.onOpenCash,
    this.onOpenSettings,
    this.onOpenPos,
    super.key,
  });
  final SaleReturnRepository repository;
  final String saleId;
  final VoidCallback? onOpenCash, onOpenSettings, onOpenPos;
  @override
  ConsumerState<SaleReturnSection> createState() => _SaleReturnSectionState();
}

final class _SaleReturnSectionState extends ConsumerState<SaleReturnSection> {
  late Future<(SaleReturnState, PendingSaleReturn?)> _state = _load();
  Future<(SaleReturnState, PendingSaleReturn?)> _load() async => (
    await widget.repository.load(widget.saleId),
    await widget.repository.pending(widget.saleId),
  );
  bool _open = false;
  Future<void> _edit(
    SaleReturnState state,
    SaleReturnKind kind, {
    PendingSaleReturn? attempt,
    int? maximumRefundMinor,
  }) async {
    if (_open) return;
    _open = true;
    final scope = ref.read(commercialAccessProvider);
    final prompt = scope.canRequest(AccessAction.refundOrVoid)
        ? ownerApprovalPrompt(
            context,
            scope,
            ref.read(ownerApprovalControllerProvider),
          )
        : null;
    try {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => SaleReturnDialog(
          repository: widget.repository,
          state: state,
          kind: kind,
          attempt: attempt,
          maximumRefundMinor: maximumRefundMinor,
          approvalPrompt: prompt,
        ),
      );
    } finally {
      _open = false;
      if (mounted) {
        ref.invalidate(cashAccessProvider);
        setState(() => _state = _load());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final accessState = ref.watch(cashAccessProvider);
    final access = ref.watch(commercialAccessProvider);
    final canReturn =
        access.allows(AccessAction.refundOrVoid) ||
        (ref.watch(ownerApprovalControllerProvider) != null &&
            access.canRequest(AccessAction.refundOrVoid));
    return FutureBuilder<(SaleReturnState, PendingSaleReturn?)>(
      future: _state,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        final result = snapshot.data;
        if (result == null) {
          return OutlinedButton(
            onPressed: () => setState(() => _state = _load()),
            child: Text(l10n.retry),
          );
        }
        final (state, attempt) = result;
        final currency = state.sale.quote.header.currency;
        final status = state.count == 0
            ? l10n.returnNoEvents
            : state.complete
            ? (state.recent.first.kind == SaleReturnKind.cancellation
                  ? l10n.returnCancelled
                  : l10n.returnComplete)
            : l10n.returnPartial;
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Material(
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.dividerColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.returnSection,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(status),
                  if (state.count > 0) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${l10n.returnRefunded}: ${money.formatWithCode(Money(state.refundedMinor, currency))}',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      '${l10n.returnRemainingValue}: ${money.formatWithCode(state.sale.quote.header.total - Money(state.refundedMinor, currency))}',
                    ),
                    const Divider(height: 20),
                    for (final event in state.recent)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${event.kind == SaleReturnKind.cancellation ? l10n.returnCancelled : l10n.returnNew} · ${money.formatWithCode(Money(event.totalMinor, currency))}',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              DateFormat.yMMMd(
                                Localizations.localeOf(context).toString(),
                              ).add_jm().format(
                                DateTime.fromMillisecondsSinceEpoch(
                                  event.recordedAt,
                                  isUtc: true,
                                ).toLocal(),
                              ),
                            ),
                            Text(event.reason),
                            SelectableText(
                              event.id,
                              style: theme.textTheme.bodySmall,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ReceiptPreviewButton(
                                key: ValueKey(event.id),
                                load: (context, settings) => loadReturnReceipt(
                                  context,
                                  state.sale.id,
                                  event.id,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (state.count > state.recent.length)
                      Text(
                        '${l10n.returnRecentOnly} (${state.recent.length}/${state.count})',
                      ),
                  ],
                  if (attempt != null) ...[
                    const SizedBox(height: 12),
                    Text(l10n.returnPreparedHelp),
                    FilledButton(
                      onPressed: () =>
                          _edit(state, attempt.plan.kind, attempt: attempt),
                      child: Text(l10n.returnResume),
                    ),
                  ] else if (state.hasCredit)
                    Text(l10n.returnCreditBlocked)
                  else if (!state.complete) ...[
                    const SizedBox(height: 12),
                    if (canReturn)
                      _returnActions(context, state, accessState)
                    else
                      Text(l10n.accessOwnerRequired),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _returnActions(
    BuildContext context,
    SaleReturnState state,
    AsyncValue<CashAccess> accessState,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final currency = state.sale.quote.header.currency;
    final remaining =
        state.sale.quote.header.total.minorUnits - state.refundedMinor;
    final tenders = ReturnAllocation.tenders(
      state.sale,
      state.refundedMinor,
      remaining,
    );
    final cashMinor = tenders
        .where((p) => p.kind == PaymentKind.cash)
        .fold<int>(0, (sum, p) => sum + p.minor);
    if (accessState.isLoading) return const LinearProgressIndicator();
    final access = accessState.value;
    if (accessState.hasError || access == null) {
      return CashAccessNotice(
        compact: true,
        title: l10n.cashAccessUnavailable,
        description: l10n.cashAccessUnavailableHelp,
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(cashAccessProvider),
      );
    }
    if (access.pendingReturnSaleId != null) {
      return Text(l10n.returnPendingOther);
    }
    if (access.pendingCheckout) {
      return CashAccessNotice(
        compact: true,
        title: l10n.checkoutRecovery,
        description: l10n.returnPendingCheckout,
        actionLabel: l10n.cashAccessGoToPos,
        onAction: widget.onOpenPos,
        icon: Icons.receipt_long_outlined,
      );
    }
    final currencyMatches =
        access.baseCurrency == currency && access.openCurrency == currency;
    final maximum = ReturnAllocation.maximumRefundable(
      tenders,
      currencyMatches ? access.availableMinor : 0,
    );
    final limited = maximum < remaining;
    Widget? notice;
    if (cashMinor > 0 && access.baseCurrency != currency) {
      final hasOpen = access.openCurrency != null;
      notice = CashAccessNotice(
        compact: true,
        title: l10n.returnCurrencyMismatch,
        description:
            '${l10n.returnCurrencyMismatchHelp} (${currency.code} / ${access.baseCurrency.code}). ${hasOpen ? l10n.returnCloseCashFirst : l10n.returnChangeCurrencyFirst}',
        actionLabel: hasOpen ? l10n.cashAccessGoToCash : l10n.appSettingsTitle,
        onAction: hasOpen ? widget.onOpenCash : widget.onOpenSettings,
      );
    } else if (cashMinor > 0 && access.openCurrency != currency) {
      notice = CashAccessNotice(
        compact: true,
        title: l10n.cashClosed,
        description: l10n.returnCashClosedHelp,
        actionLabel: l10n.cashAccessGoToCash,
        onAction: widget.onOpenCash,
      );
    } else if (limited) {
      notice = CashAccessNotice(
        compact: true,
        title: l10n.returnCashInsufficient,
        description: l10n.returnCashPartialHelp,
        actionLabel: l10n.cashAccessGoToCash,
        onAction: widget.onOpenCash,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?notice,
        // A zero-value return has no cash tender. A non-cash prefix remains
        // refundable even if the subsequent cash tender is unavailable.
        if (!limited || maximum > 0) ...[
          if (limited) ...[
            const SizedBox(height: 12),
            Text(
              '${l10n.returnAvailableNow}: ${MoneyDisplay.of(context).formatWithCode(Money(maximum, currency))}',
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => _edit(
                  state,
                  SaleReturnKind.refund,
                  maximumRefundMinor: maximum,
                ),
                child: Text(l10n.returnNew),
              ),
              if (state.count == 0 && !limited)
                OutlinedButton(
                  onPressed: () => _edit(
                    state,
                    SaleReturnKind.cancellation,
                    maximumRefundMinor: maximum,
                  ),
                  child: Text(l10n.returnCancelSale),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
