import 'package:material_ui/material_ui.dart';

import '../../../access/domain/commercial_access.dart';
import '../../../../core/domain/money.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_return.dart';
import '../../domain/sale_payments.dart';
import 'payment_kind_label.dart';

String saleReturnError(AppLocalizations l10n, Object error) {
  if (error is SaleReturnException) {
    return switch (error.reason) {
      SaleReturnFailure.creditSale => l10n.returnCreditBlocked,
      SaleReturnFailure.cashRequired => l10n.returnCashRequired,
      SaleReturnFailure.insufficientCash => l10n.returnCashInsufficient,
      SaleReturnFailure.pendingCheckout => l10n.returnPendingCheckout,
      SaleReturnFailure.pendingReturn => l10n.returnPendingOther,
      SaleReturnFailure.stockUnavailable => l10n.returnStockUnavailable,
      SaleReturnFailure.invalidSelection => l10n.returnInvalidSelection,
      SaleReturnFailure.invalidReason => l10n.returnReasonRequired,
      SaleReturnFailure.notConfirmed => l10n.returnConfirmPaid,
      SaleReturnFailure.stale => l10n.returnStale,
      SaleReturnFailure.unavailable => l10n.salesLoadFailed,
    };
  }
  if (error is FormatException || error is RangeError) {
    return l10n.returnInvalidSelection;
  }
  return l10n.returnSaveFailed;
}

/// Selection and review are separate steps. A committed event is never edited.
final class SaleReturnDialog extends StatefulWidget {
  const SaleReturnDialog({
    required this.repository,
    required this.state,
    required this.kind,
    this.attempt,
    this.maximumRefundMinor,
    this.approvalPrompt,
    super.key,
  });
  final SaleReturnRepository repository;
  final SaleReturnState state;
  final SaleReturnKind kind;
  final PendingSaleReturn? attempt;
  final int? maximumRefundMinor;
  final OwnerApprovalPrompt? approvalPrompt;

  @override
  State<SaleReturnDialog> createState() => _SaleReturnDialogState();
}

final class _SaleReturnDialogState extends State<SaleReturnDialog> {
  final _selected = <int>{};
  final _quantities = <int, String>{};
  final _restock = <int, bool>{};
  final _reason = TextEditingController();
  late final String _id = widget.attempt?.id ?? widget.repository.newId();
  SaleReturnPlan? _plan;
  bool _busy = false;
  bool _confirmed = false;
  bool _attempted = false;
  bool _prepared = false;
  String? _error;
  bool get _cancelSale => widget.kind == SaleReturnKind.cancellation;

  @override
  void initState() {
    super.initState();
    final attempt = widget.attempt;
    if (attempt != null) {
      _plan = attempt.plan;
      _reason.text = attempt.reason;
      _prepared = true;
      _confirmed = attempt.confirmed;
      _attempted = attempt.confirmed;
    } else if (_cancelSale) {
      for (var i = 0; i < widget.state.sale.quote.lines.length; i++) {
        if (widget.state.remaining(i) > 0) _selected.add(i);
      }
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String _quantity(int i) =>
      _quantities[i] ??
      ExactQuantity(
        widget.state.remaining(i),
        widget.state.sale.quote.lines[i].unit,
      ).toDecimalString();

  int? _selectedTotalMinor() {
    if (_selected.isEmpty) return null;
    var total = 0;
    try {
      for (final i in _selected) {
        final line = widget.state.sale.quote.lines[i];
        final quantity = ExactQuantity.parse(_quantity(i), line.unit).steps;
        if (quantity <= 0 || quantity > widget.state.remaining(i)) {
          return null;
        }
        final amounts = ReturnAllocation.lineAmounts(
          line,
          widget.state.progress[i]?.quantity ?? 0,
          quantity,
        );
        total += amounts.netMinor + amounts.taxMinor;
      }
      return total;
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    } on SaleReturnException {
      return null;
    }
  }

  Future<void> _preview() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    try {
      if (_selected.isEmpty || _selected.any((i) => !_restock.containsKey(i))) {
        throw const SaleReturnException(SaleReturnFailure.invalidSelection);
      }
      final total = _selectedTotalMinor();
      if (total == null) {
        throw const SaleReturnException(SaleReturnFailure.invalidSelection);
      }
      final maximum = widget.maximumRefundMinor;
      if (maximum != null && total > maximum) {
        throw const SaleReturnException(SaleReturnFailure.insufficientCash);
      }
      final selections = [
        for (final i in _selected)
          (
            position: i,
            quantity: ExactQuantity.parse(
              _quantity(i),
              widget.state.sale.quote.lines[i].unit,
            ).steps,
            restock: _restock[i]!,
          ),
      ];
      setState(() {
        _busy = true;
        _error = null;
      });
      final plan = await widget.repository.preview(
        widget.state.sale.id,
        widget.kind,
        selections,
      );
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _confirmed = false;
      });
    } catch (error) {
      if (mounted) setState(() => _error = saleReturnError(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _prepare() async {
    if (_busy || _plan == null) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final plan = _plan!;
      final reason = _reason.text.trim();
      final prompt = widget.approvalPrompt;
      final approval = prompt == null
          ? null
          : await prompt(
              saleReturnApproval(plan, _id, reason),
              '${_cancelSale ? l10n.returnCancelSale : l10n.returnNew} · ${MoneyDisplay.of(context).formatWithCode(plan.total)}\n${plan.saleId}\n$reason',
            );
      if (!mounted || (prompt != null && approval == null)) return;
      final attempt = await widget.repository.prepare(
        plan,
        _id,
        reason,
        approval: approval,
      );
      if (mounted) {
        setState(() {
          _plan = attempt.plan;
          _reason.text = attempt.reason;
          _prepared = true;
          _confirmed = attempt.confirmed;
          _attempted = attempt.confirmed;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = saleReturnError(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _abandon() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.returnAbandon),
        content: Text(l10n.returnAbandonHelp),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.returnNoMoney),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    try {
      await widget.repository.abandon(_id, noRefundMade: true);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = saleReturnError(l10n, error);
        });
      }
    }
  }

  Future<void> _commit() async {
    if (_busy || _plan == null || !_confirmed || !_prepared) return;
    final l10n = AppLocalizations.of(context)!;
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = l10n.returnReasonRequired);
      return;
    }
    setState(() {
      _busy = true;
      _attempted = true;
      _error = null;
    });
    try {
      await widget.repository.commit(
        _plan!,
        _id,
        _reason.text,
        confirmed: true,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error =
              '${saleReturnError(l10n, error)}\n${l10n.returnRetryWarning}';
        });
      }
    }
  }

  void _selectAll(bool selected) => setState(() {
    _selected.clear();
    if (selected) {
      for (var i = 0; i < widget.state.sale.quote.lines.length; i++) {
        if (widget.state.remaining(i) > 0) _selected.add(i);
      }
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final plan = _plan;
    final total = plan == null ? _selectedTotalMinor() : null;
    final maximum = widget.maximumRefundMinor;
    final overLimit = maximum != null && total != null && total > maximum;
    final selectionReady =
        total != null && !overLimit && _selected.every(_restock.containsKey);
    final header = _header(context, plan);
    final footer = _footer(context, plan, total, selectionReady, overLimit);
    final lines = widget.state.sale.quote.lines;
    final itemCount = plan == null ? lines.length + 1 : plan.lines.length + 2;

    Widget item(BuildContext context, int index) {
      if (plan == null) {
        if (index == 0) {
          return _selectionTools(context);
        }
        return _selectionRow(context, index - 1);
      }
      if (index == 0) {
        return _reviewSummary(context, plan);
      }
      if (index == plan.lines.length + 1) {
        return _reasonSection(context);
      }
      final line = plan.lines[index - 1];
      final original = lines[line.position];
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReturnValueRow(
              label: original.name,
              value: money.formatWithCode(
                Money(line.netMinor + line.taxMinor, plan.currency),
              ),
              subtitle:
                  '${ExactQuantity(line.quantity, original.unit).display} · '
                  '${line.restocked > 0 ? l10n.returnRestock : l10n.returnNoRestock}',
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
          ],
        ),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: theme.brightness == Brightness.dark
            ? theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface
            : theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 760,
          height: 670,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              // At extreme heights or text scales, let the entire dialog scroll
              // instead of allowing a fixed header/footer to crush the body.
              final pinned =
                  constraints.maxHeight >= 490 * scale &&
                  constraints.maxWidth >= 430 * scale;
              final inset = constraints.maxWidth < 500 ? 16.0 : 24.0;
              final body = SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 16, inset, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    item,
                    childCount: itemCount,
                  ),
                ),
              );
              if (!pinned) {
                return CustomScrollView(
                  key: ValueKey(('return-compact', plan != null, _prepared)),
                  slivers: [
                    SliverToBoxAdapter(child: header),
                    body,
                    SliverToBoxAdapter(child: footer),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const Divider(height: 1),
                  Expanded(
                    child: CustomScrollView(
                      key: ValueKey(('return-body', plan != null, _prepared)),
                      slivers: [body],
                    ),
                  ),
                  const Divider(height: 1),
                  footer,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, SaleReturnPlan? plan) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _cancelSale ? l10n.returnCancelSale : l10n.returnNew,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _prepared
                      ? l10n.returnPendingTitle
                      : plan == null
                      ? '1 / 2 · ${l10n.returnSelect}'
                      : '2 / 2 · ${l10n.returnReview}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.close,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _selectionTools(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.returnSelectHelp, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (!_cancelSale)
              TextButton(
                onPressed: _busy ? null : () => _selectAll(true),
                child: Text(l10n.returnSelectAll),
              ),
            if (!_cancelSale)
              TextButton(
                onPressed: _busy ? null : () => _selectAll(false),
                child: Text(l10n.returnClear),
              ),
            TextButton(
              onPressed: _busy || _selected.isEmpty
                  ? null
                  : () => setState(() {
                      for (final i in _selected) {
                        _restock[i] = true;
                      }
                    }),
              child: Text(l10n.returnRestockAll),
            ),
            TextButton(
              onPressed: _busy || _selected.isEmpty
                  ? null
                  : () => setState(() {
                      for (final i in _selected) {
                        _restock[i] = false;
                      }
                    }),
              child: Text(l10n.returnDiscardAll),
            ),
          ],
        ),
        const Divider(),
      ],
    );
  }

  Widget _selectionRow(BuildContext context, int i) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final line = widget.state.sale.quote.lines[i];
    final remaining = widget.state.remaining(i);
    final selected = _selected.contains(i);
    final money = MoneyDisplay.of(context);
    return Column(
      key: ValueKey(i),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: selected,
          onChanged: _busy || _cancelSale || remaining == 0
              ? null
              : (value) => setState(() {
                  if (value == true) {
                    _selected.add(i);
                  } else {
                    _selected.remove(i);
                  }
                }),
          title: Text(line.name, style: theme.textTheme.titleSmall),
          subtitle: Text(
            '${l10n.returnRemaining}: ${remaining == 0 ? '0' : ExactQuantity(remaining, line.unit).display} · ${money.formatWithCode(line.total)}',
          ),
        ),
        if (selected)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.returnQuantity, style: theme.textTheme.labelMedium),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: TextFormField(
                    key: ValueKey('return-quantity-$i'),
                    initialValue: _quantity(i),
                    enabled: !_busy && !_cancelSale,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) =>
                        setState(() => _quantities[i] = value),
                    decoration: InputDecoration(hintText: l10n.returnQuantity),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.returnStockDestination,
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.returnRestock),
                      selected: _restock[i] == true,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _restock[i] = true),
                    ),
                    ChoiceChip(
                      label: Text(l10n.returnNoRestock),
                      selected: _restock[i] == false,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _restock[i] = false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }

  Widget _reviewSummary(BuildContext context, SaleReturnPlan plan) {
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
                      child: _ReturnValueRow(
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
        if (_prepared) ...[
          const SizedBox(height: 16),
          _refundNotice(context, plan),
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

  Widget _reasonSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.returnReason, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (_prepared)
            SelectableText(_reason.text)
          else
            TextField(
              controller: _reason,
              enabled: !_busy,
              minLines: 2,
              maxLines: 3,
              maxLength: 240,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l10n.returnReasonPlaceholder,
              ),
            ),
        ],
      ),
    );
  }

  Widget _refundNotice(BuildContext context, SaleReturnPlan plan) {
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
              value: _confirmed,
              onChanged: _busy || _attempted
                  ? null
                  : (value) => setState(() => _confirmed = value ?? false),
              title: Text(l10n.returnConfirmPaid),
            ),
          ],
        ),
      ),
    );
  }

  Widget _footer(
    BuildContext context,
    SaleReturnPlan? plan,
    int? total,
    bool selectionReady,
    bool overLimit,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final maximum = widget.maximumRefundMinor;
    final currency = widget.state.sale.quote.header.currency;
    final error = _error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (plan == null && total != null) ...[
            _ReturnValueRow(
              label: l10n.returnTotal,
              value: money.formatWithCode(Money(total, currency)),
            ),
            const SizedBox(height: 8),
          ],
          if (maximum != null && overLimit)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${l10n.returnAvailableNow}: ${money.formatWithCode(Money(maximum, currency))}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (plan == null &&
              _selected.isNotEmpty &&
              !selectionReady &&
              !overLimit)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.returnInvalidSelection,
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (error != null) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 76),
              child: SingleChildScrollView(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (plan != null && !_prepared) ...[
            Text(
              l10n.returnPrepareHelp,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (plan != null && !_prepared)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _plan = null;
                          _confirmed = false;
                          _error = null;
                        }),
                  child: Text(l10n.returnBack),
                )
              else if (_prepared && !_attempted)
                TextButton(
                  onPressed: _busy ? null : _abandon,
                  child: Text(l10n.returnAbandon),
                ),
              FilledButton(
                onPressed: _busy
                    ? null
                    : plan == null
                    ? (selectionReady ? _preview : null)
                    : !_prepared
                    ? (_reason.text.trim().isEmpty ? null : _prepare)
                    : !_confirmed
                    ? null
                    : _commit,
                child: Text(
                  _busy
                      ? l10n.returnSaving
                      : plan == null
                      ? l10n.returnReview
                      : !_prepared
                      ? l10n.returnPrepare
                      : _attempted
                      ? l10n.retry
                      : l10n.returnCommit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Keep values aligned to the trailing edge while allowing both columns to wrap.
/// On very narrow layouts, use a stacked row rather than truncating money.
final class _ReturnValueRow extends StatelessWidget {
  const _ReturnValueRow({
    required this.label,
    required this.value,
    this.subtitle,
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
