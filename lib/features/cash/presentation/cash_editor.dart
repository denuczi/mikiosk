part of 'cash_screen.dart';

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
