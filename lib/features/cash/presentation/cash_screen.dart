import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../app/widgets/payment_kind_label.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/cash_session.dart';

String _date(BuildContext context, int timestamp) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(
          DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal(),
        );

final class CashScreen extends StatefulWidget {
  const CashScreen({
    required this.repository,
    required this.currency,
    this.onOpenSale,
    super.key,
  });
  final CashRepository repository;
  final Currency currency;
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

  void _refresh() => setState(() {
    _data = _load();
  });

  Future<void> _edit(_CashAction action, [CashSession? session]) async {
    if (_dialogOpen) return;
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
        ),
      );
    } finally {
      _dialogOpen = false;
      if (mounted) _refresh();
    }
  }

  Future<void> _detail(CashSession session) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _CashDetails(
        repository: widget.repository,
        session: session,
        onOpenSale: widget.onOpenSale,
      ),
    );
    if (mounted) _refresh();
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
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cashTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.retry,
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.cashSubtitle, style: theme.textTheme.bodyMedium),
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
                return ListView(
                  children: [
                    _CashPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    current == null
                                        ? Icons.lock_outline
                                        : Icons.lock_open_rounded,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    current == null
                                        ? l10n.cashClosed
                                        : l10n.cashOpen,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              if (current == null)
                                FilledButton.icon(
                                  key: const Key('cash-open'),
                                  onPressed: pending
                                      ? null
                                      : () => _edit(_CashAction.open),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(l10n.cashOpenAction),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (pending) ...[
                            Text(
                              l10n.cashPending,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (current == null)
                            Text(l10n.cashActivationHint)
                          else ...[
                            Text(
                              _date(context, current.openedAt),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            _CashSummary(session: current),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  key: const Key('cash-deposit'),
                                  onPressed: pending
                                      ? null
                                      : () =>
                                            _edit(_CashAction.deposit, current),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(l10n.cashDeposit),
                                ),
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
                                OutlinedButton(
                                  onPressed: () => _detail(current),
                                  child: Text(l10n.cashDetails),
                                ),
                                FilledButton(
                                  key: const Key('cash-close'),
                                  onPressed: pending
                                      ? null
                                      : () => _edit(_CashAction.close, current),
                                  child: Text(l10n.cashCloseAction),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            l10n.cashAccountHint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.cashHistory,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (history.isEmpty)
                      _CashPanel(child: Text(l10n.cashHistoryEmpty)),
                    for (final session in history.take(CashRepository.pageSize))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _CashPanel(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '#${session.id} · ${_date(context, session.openedAt)}',
                            ),
                            subtitle: Text(
                              '${l10n.cashCounted}: ${MoneyDisplay.of(context).formatWithCode(session.counted!)}\n${l10n.cashDifference}: ${MoneyDisplay.of(context).formatWithCode(session.difference!)}',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _detail(session),
                          ),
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

final class _CashPanel extends StatelessWidget {
  const _CashPanel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Theme.of(context).dividerColor),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}

final class _CashSummary extends StatelessWidget {
  const _CashSummary({required this.session});
  final CashSession session;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final items = [
      (l10n.cashOpening, session.opening),
      (l10n.cashSales, session.cashSales),
      (l10n.cashDeposit, session.deposits),
      (l10n.cashWithdrawal, session.withdrawals),
      (l10n.cashNonCash, session.nonCashSales),
      (l10n.cashCredit, session.creditSales),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.cashExpected, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(
          money.formatWithCode(session.expected),
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: 180,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.$1, style: theme.textTheme.bodySmall),
                    Text(
                      money.formatWithCode(item.$2),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (!session.isOpen) ...[
          const Divider(height: 24),
          Text(
            '${l10n.cashCounted}: ${money.formatWithCode(session.counted!)}',
          ),
          Text(
            '${l10n.cashDifference}: ${money.formatWithCode(session.difference!)}',
          ),
          if (session.closingNote case final note?) Text(note),
          Text('${l10n.cashClosed}: ${_date(context, session.closedAt!)}'),
        ],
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
  });
  final CashRepository repository;
  final Currency currency;
  final _CashAction action;
  final CashSession? session;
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
          await widget.repository.move(
            widget.session!,
            CashMovementKind.deposit,
            amount,
            _reason.text,
          );
        case _CashAction.withdrawal:
          await widget.repository.move(
            widget.session!,
            CashMovementKind.withdrawal,
            amount,
            _reason.text,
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
        if (opening) Text(l10n.cashActivationHint),
        if (closing)
          Text(
            '${l10n.cashExpected}: ${MoneyDisplay.of(context).formatWithCode(widget.session!.expected)}',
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
          Text(
            '${l10n.cashDifference}: ${MoneyDisplay.of(context).formatWithCode(difference)}',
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
    required this.session,
    this.onOpenSale,
  });
  final CashRepository repository;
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
        _CashSummary(session: widget.session),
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
                        '${row.reason}\n${row.expenseSequence == null ? '' : '${l10n.expenseCashOrigin} #${row.expenseSequence} · '}${_date(context, row.recordedAt)}${row.saleReturnId == null ? '' : '\n${l10n.returnCashOrigin}: ${row.saleReturnId}'}',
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
                        '${_date(context, row.finalizedAt)} · ${row.id}',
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
