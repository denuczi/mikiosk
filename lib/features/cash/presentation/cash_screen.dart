import '../../access/domain/commercial_access.dart';
import '../../../app/documents/pdf_export_button.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../app/widgets/management_page_header.dart';
import '../../../app/widgets/payment_kind_label.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/cash_session.dart';
import 'cash_session_widgets.dart';

final class CashScreen extends StatefulWidget {
  const CashScreen({
    required this.repository,
    required this.currency,
    this.onOpenSale,
    this.onOpenPos,
    this.onOpenHistory,
    this.allowManualMovements = true,
    this.approvalPrompt,
    this.allowExport = true,
    super.key,
  });
  final CashRepository repository;
  final bool allowManualMovements, allowExport;
  final OwnerApprovalPrompt? approvalPrompt;
  final Currency currency;
  final VoidCallback? onOpenPos, onOpenHistory;
  final Future<void> Function(BuildContext, String)? onOpenSale;

  @override
  State<CashScreen> createState() => _CashScreenState();
}

final class _CashScreenState extends State<CashScreen> {
  late Future<(CashSession?, List<CashSession>, bool)> _data = _load();
  int? _beforeId;
  final _previous = <int?>[];
  bool _dialogOpen = false;

  Future<(CashSession?, List<CashSession>, bool)> _load() async => (
    await widget.repository.current(),
    await widget.repository.history(beforeId: _beforeId),
    await widget.repository.hasPendingCheckout(),
  );

  @override
  void didUpdateWidget(covariant CashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.currency != widget.currency) {
      _beforeId = null;
      _previous.clear();
      _data = _load();
    }
  }

  void _refresh() => setState(() {
    _data = _load();
  });

  Future<void> _edit(_CashAction action, [CashSession? session]) async {
    if (_dialogOpen ||
        (!widget.allowManualMovements &&
            (action == _CashAction.deposit ||
                action == _CashAction.withdrawal))) {
      return;
    }
    _dialogOpen = true;
    try {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _CashEditor(
          repository: widget.repository,
          currency: widget.currency,
          action: action,
          session: session,
          approvalPrompt: widget.approvalPrompt,
        ),
      );
    } finally {
      _dialogOpen = false;
      if (mounted) {
        _refresh();
      }
    }
  }

  Future<void> _detail(CashSession session) async {
    if (_dialogOpen) {
      return;
    }
    _dialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => _CashDetails(
          allowExport: widget.allowExport,
          repository: widget.repository,
          session: session,
          onOpenSale: widget.onOpenSale,
        ),
      );
    } finally {
      _dialogOpen = false;
      if (mounted) {
        _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ManagementPageHeader(
            title: l10n.cashTitle,
            description: l10n.cashSubtitle,
            compactAction: true,
            action: IconButton(
              tooltip: l10n.retry,
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<(CashSession?, List<CashSession>, bool)>(
              future: _data,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: OutlinedButton(
                      onPressed: _refresh,
                      child: Text(l10n.cashLoadFailed),
                    ),
                  );
                }
                final (current, history, pending) = snapshot.requireData;
                final visibleHistory = history
                    .take(CashRepository.pageSize)
                    .toList(growable: false);
                return ListView(
                  children: [
                    CashPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                current == null
                                    ? Icons.lock_outline
                                    : Icons.lock_open_rounded,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      current == null
                                          ? l10n.cashClosed
                                          : '${l10n.cashOpen} · #${current.id}',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (current != null)
                                      Text(
                                        '${l10n.cashOpenedAt}: ${formatCashDate(context, current.openedAt)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (pending) ...[
                            const SizedBox(height: 14),
                            _PendingNotice(
                              onOpenPos: widget.onOpenPos,
                              onOpenHistory: widget.onOpenHistory,
                            ),
                          ],
                          const SizedBox(height: 18),
                          if (current == null) ...[
                            Text(
                              l10n.cashClosedIntro,
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton.icon(
                                key: const Key('cash-open'),
                                onPressed: pending
                                    ? null
                                    : () => _edit(_CashAction.open),
                                icon: const Icon(Icons.add_rounded),
                                label: Text(l10n.cashOpenAction),
                              ),
                            ),
                          ] else ...[
                            CashSessionSummary(session: current),
                            const Divider(height: 30),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final secondary = Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (widget.allowManualMovements)
                                      OutlinedButton.icon(
                                        key: const Key('cash-deposit'),
                                        onPressed: pending
                                            ? null
                                            : () => _edit(
                                                _CashAction.deposit,
                                                current,
                                              ),
                                        icon: const Icon(Icons.add_rounded),
                                        label: Text(l10n.cashDeposit),
                                      ),
                                    if (widget.allowManualMovements)
                                      OutlinedButton.icon(
                                        key: const Key('cash-withdraw'),
                                        onPressed: pending
                                            ? null
                                            : () => _edit(
                                                _CashAction.withdrawal,
                                                current,
                                              ),
                                        icon: const Icon(Icons.remove_rounded),
                                        label: Text(l10n.cashWithdrawal),
                                      ),
                                    TextButton(
                                      onPressed: () => _detail(current),
                                      child: Text(l10n.cashDetails),
                                    ),
                                  ],
                                );
                                final close = FilledButton(
                                  key: const Key('cash-close'),
                                  onPressed: pending
                                      ? null
                                      : () => _edit(_CashAction.close, current),
                                  child: Text(l10n.cashCloseAction),
                                );
                                if (constraints.maxWidth <
                                    850 *
                                        (MediaQuery.textScalerOf(context)
                                                .scale(14) /
                                            14)) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      secondary,
                                      const SizedBox(height: 12),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: close,
                                      ),
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(child: secondary),
                                    const SizedBox(width: 12),
                                    close,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(l10n.cashHelpTitle),
                                    scrollable: true,
                                    content: Text(l10n.cashAccountHint),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
                                        child: Text(l10n.close),
                                      ),
                                    ],
                                  ),
                                ),
                                icon: const Icon(Icons.info_outline, size: 18),
                                label: Text(l10n.cashHelpTitle),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (current != null) ...[
                      const SizedBox(height: 12),
                      CashPanel(child: CashNonCashSummary(session: current)),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      l10n.cashHistory,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (history.isEmpty)
                      CashPanel(
                        child: Text(
                          _beforeId == null
                              ? l10n.cashNoClosures
                              : l10n.cashHistoryEmpty,
                        ),
                      )
                    else
                      CashPanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < visibleHistory.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              CashClosureRow(
                                key: ValueKey(
                                  'cash-history-${visibleHistory[i].id}',
                                ),
                                session: visibleHistory[i],
                                onTap: () => _detail(visibleHistory[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      children: [
                        if (_previous.isNotEmpty)
                          OutlinedButton(
                            onPressed: () {
                              _beforeId = _previous.removeLast();
                              _refresh();
                            },
                            child: Text(l10n.cashPrevious),
                          ),
                        if (history.length > CashRepository.pageSize)
                          OutlinedButton(
                            onPressed: () {
                              _previous.add(_beforeId);
                              _beforeId =
                                  history[CashRepository.pageSize - 1].id;
                              _refresh();
                            },
                            child: Text(l10n.cashNext),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _PendingNotice extends StatelessWidget {
  const _PendingNotice({this.onOpenPos, this.onOpenHistory});
  final VoidCallback? onOpenPos, onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.cashPendingTitle,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(l10n.cashPendingHelp),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (onOpenPos != null)
              TextButton(
                onPressed: onOpenPos,
                child: Text(l10n.cashAccessGoToPos),
              ),
            if (onOpenHistory != null)
              TextButton(
                onPressed: onOpenHistory,
                child: Text(l10n.salesHistoryTitle),
              ),
          ],
        ),
      ],
    );
  }
}

enum _CashAction { open, deposit, withdrawal, close }

final class _CashEditor extends StatefulWidget {
  const _CashEditor({
    required this.repository,
    required this.currency,
    required this.action,
    this.session,
    this.approvalPrompt,
  });
  final CashRepository repository;
  final Currency currency;
  final _CashAction action;
  final CashSession? session;
  final OwnerApprovalPrompt? approvalPrompt;
  @override
  State<_CashEditor> createState() => _CashEditorState();
}

final class _CashEditorState extends State<_CashEditor> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Money _parse() => Money.fromDecimal(
    MoneyDisplay.of(context).canonicalPrice(_amount.text, widget.currency),
    widget.currency,
  );
  Future<void> _save() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final amount = _parse();
      switch (widget.action) {
        case _CashAction.open:
          await widget.repository.open(amount);
        case _CashAction.deposit:
        case _CashAction.withdrawal:
          final kind = widget.action == _CashAction.deposit
              ? CashMovementKind.deposit
              : CashMovementKind.withdrawal;
          final reason = _reason.text.trim();
          if (amount.minorUnits <= 0) {
            throw const CashException(CashFailure.invalidAmount);
          }
          if (reason.isEmpty) {
            throw const CashException(CashFailure.invalidReason);
          }
          final prompt = widget.approvalPrompt;
          final approval = prompt == null
              ? null
              : await prompt(
                  cashMovementApproval(widget.session!, kind, amount, reason),
                  '${kind == CashMovementKind.deposit ? l10n.cashDeposit : l10n.cashWithdrawal} · ${MoneyDisplay.of(context).formatWithCode(amount)}\n$reason',
                );
          if (!mounted || (prompt != null && approval == null)) return;
          await widget.repository.move(
            widget.session!,
            kind,
            amount,
            reason,
            approval: approval,
          );
        case _CashAction.close:
          await widget.repository.close(widget.session!, amount, _reason.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on CashException catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.reason) {
            CashFailure.stale => l10n.cashStale,
            CashFailure.pendingCheckout => l10n.cashPending,
            CashFailure.invalidAmount => l10n.cashInvalidAmount,
            CashFailure.invalidReason => l10n.cashReasonRequired,
            CashFailure.insufficientCash => l10n.cashInsufficient,
          },
        );
      }
    } on FormatException {
      if (mounted) setState(() => _error = l10n.cashInvalidAmount);
    } on RangeError {
      if (mounted) setState(() => _error = l10n.cashInvalidAmount);
    } on Object {
      if (mounted) setState(() => _error = l10n.cashSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = switch (widget.action) {
      _CashAction.open => l10n.cashOpenAction,
      _CashAction.deposit => l10n.cashDeposit,
      _CashAction.withdrawal => l10n.cashWithdrawal,
      _CashAction.close => l10n.cashCloseAction,
    };
    final closing = widget.action == _CashAction.close;
    final opening = widget.action == _CashAction.open;
    Money? difference;
    if (closing) {
      try {
        difference = _parse() - widget.session!.expected;
      } on Object {
        difference = null;
      }
    }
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
          key: const Key('cash-confirm'),
          onPressed: _busy ? null : _save,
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
        if (opening) Text(l10n.cashOpeningHelp),
        if (closing || widget.action == _CashAction.withdrawal)
          CashAmountLine(
            label: l10n.cashExpected,
            amount: widget.session!.expected,
            emphasize: true,
          ),
        const SizedBox(height: 12),
        Text(
          opening
              ? l10n.cashOpening
              : closing
              ? l10n.cashCounted
              : l10n.cashAmount,
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('cash-amount'),
          controller: _amount,
          enabled: !_busy,
          autofocus: true,
          maxLength: 32,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            suffixText: widget.currency.code,
            counterText: '',
          ),
        ),
        if (difference != null) ...[
          const SizedBox(height: 10),
          CashAmountLine(
            label: l10n.cashDifference,
            amount: difference,
            emphasize: true,
            color: difference.minorUnits < 0
                ? Theme.of(context).colorScheme.error
                : null,
          ),
        ],
        if (!opening) ...[
          const SizedBox(height: 16),
          Text(closing ? l10n.cashClosingNote : l10n.cashReason),
          const SizedBox(height: 6),
          TextField(
            key: const Key('cash-reason'),
            controller: _reason,
            enabled: !_busy,
            maxLength: 240,
          ),
        ],
        if (closing) Text(l10n.cashCloseHint),
      ],
    );
  }
}

final class _CashDetails extends StatefulWidget {
  const _CashDetails({
    required this.repository,
    required this.allowExport,
    required this.session,
    this.onOpenSale,
  });
  final CashRepository repository;
  final bool allowExport;
  final CashSession session;
  final Future<void> Function(BuildContext, String)? onOpenSale;
  @override
  State<_CashDetails> createState() => _CashDetailsState();
}

final class _CashDetailsState extends State<_CashDetails> {
  int? _beforeId;
  final _previous = <int?>[];
  late Future<List<CashMovement>> _data = widget.repository.movements(
    widget.session,
  );
  late final Future<Map<PaymentKind, Money>> _payments = widget.repository
      .paymentBreakdown(widget.session);
  int _tab = 0;
  String? _saleBefore;
  final _salePrevious = <String?>[];
  late Future<List<CashSale>> _sales = widget.repository.sales(widget.session);
  void _refreshSales() => setState(() {
    _sales = widget.repository.sales(widget.session, beforeId: _saleBefore);
  });
  void _refresh() => setState(() {
    _data = widget.repository.movements(widget.session, beforeId: _beforeId);
  });
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return CommerceEditorDialog(
      title: '${l10n.cashDetails} #${widget.session.id}',
      busy: false,
      maxWidth: 720,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
      children: [
        if (widget.allowExport)
          Align(
            alignment: Alignment.centerRight,
            child: PdfExportButton(
              load: (sources, _, _) =>
                  sources.cash(widget.repository, widget.session),
            ),
          ),
        CashSessionSummary(session: widget.session),
        const Divider(height: 28),
        CashNonCashSummary(session: widget.session),
        const Divider(height: 28),
        Text(
          l10n.cashPaymentBreakdown,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        FutureBuilder<Map<PaymentKind, Money>>(
          future: _payments,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return Text(l10n.cashLoadFailed);
            final amounts = snapshot.requireData;
            return Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final kind in PaymentKind.values)
                  if (amounts.containsKey(kind))
                    Text(
                      '${paymentKindLabel(l10n, kind)}: ${MoneyDisplay.of(context).formatWithCode(amounts[kind]!)}',
                    ),
              ],
            );
          },
        ),
        const Divider(height: 28),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(l10n.cashMovements),
              selected: _tab == 0,
              onSelected: (_) => setState(() => _tab = 0),
            ),
            ChoiceChip(
              label: Text(
                '${l10n.cashSessionSales} (${widget.session.saleCount})',
              ),
              selected: _tab == 1,
              onSelected: (_) => setState(() => _tab = 1),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_tab == 0)
          FutureBuilder<List<CashMovement>>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return OutlinedButton(
                  onPressed: _refresh,
                  child: Text(l10n.cashLoadFailed),
                );
              }
              final rows = snapshot.requireData;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rows.isEmpty) Text(l10n.cashHistoryEmpty),
                  for (final row in rows.take(CashRepository.pageSize))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${row.kind == CashMovementKind.deposit ? l10n.cashDeposit : l10n.cashWithdrawal} · ${MoneyDisplay.of(context).formatWithCode(row.amount)}',
                      ),
                      subtitle: Text(
                        '${row.reason}\n${row.expenseSequence == null ? '' : '${l10n.expenseCashOrigin} #${row.expenseSequence} · '}${formatCashDate(context, row.recordedAt)}${row.saleReturnId == null ? '' : '\n${l10n.returnCashOrigin}: ${row.saleReturnId}'}',
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      if (_previous.isNotEmpty)
                        OutlinedButton(
                          onPressed: () {
                            _beforeId = _previous.removeLast();
                            _refresh();
                          },
                          child: Text(l10n.cashPrevious),
                        ),
                      if (rows.length > CashRepository.pageSize)
                        OutlinedButton(
                          onPressed: () {
                            _previous.add(_beforeId);
                            _beforeId = rows[CashRepository.pageSize - 1].id;
                            _refresh();
                          },
                          child: Text(l10n.cashNext),
                        ),
                    ],
                  ),
                ],
              );
            },
          )
        else
          FutureBuilder<List<CashSale>>(
            future: _sales,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return OutlinedButton(
                  onPressed: _refreshSales,
                  child: Text(l10n.cashLoadFailed),
                );
              }
              final rows = snapshot.requireData;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rows.isEmpty) Text(l10n.cashHistoryEmpty),
                  for (final row in rows.take(CashRepository.pageSize))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        MoneyDisplay.of(context).formatWithCode(row.total),
                      ),
                      subtitle: Text(
                        '${formatCashDate(context, row.finalizedAt)} · ${row.id}',
                      ),
                      trailing: widget.onOpenSale == null
                          ? null
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: widget.onOpenSale == null
                          ? null
                          : () => widget.onOpenSale!(context, row.id),
                    ),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      if (_salePrevious.isNotEmpty)
                        OutlinedButton(
                          onPressed: () {
                            _saleBefore = _salePrevious.removeLast();
                            _refreshSales();
                          },
                          child: Text(l10n.cashPrevious),
                        ),
                      if (rows.length > CashRepository.pageSize)
                        OutlinedButton(
                          onPressed: () {
                            _salePrevious.add(_saleBefore);
                            _saleBefore = rows[CashRepository.pageSize - 1].id;
                            _refreshSales();
                          },
                          child: Text(l10n.cashNext),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
