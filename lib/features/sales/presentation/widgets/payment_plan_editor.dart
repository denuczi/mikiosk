import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_payments.dart';
import 'payment_kind_label.dart';
import 'payment_method_picker.dart';

/// Single payments always cover the total. Only split payments expose an
/// allocation field. The domain engine remains the settlement authority.
final class PaymentPlanEditor extends StatefulWidget {
  const PaymentPlanEditor({
    required this.total,
    required this.busy,
    required this.onPrepare,
    this.allowCash = true,
    this.onCredit,
    this.hasCustomer = false,
    this.maxPayments = PaymentEngine.maxPayments,
    super.key,
  });

  final Money total;
  final bool busy;
  final ValueChanged<List<PaymentInput>> onPrepare;
  final bool allowCash;
  final bool hasCustomer;
  final void Function(List<PaymentInput>, Money)? onCredit;
  final int maxPayments;

  @override
  State<PaymentPlanEditor> createState() => _PaymentPlanEditorState();
}

final class _PaymentDraft {
  _PaymentDraft(this.id, this.kind, this.applied);

  final int id;
  PaymentKind kind;
  String applied;
  String received = '';
  String reference = '';
  int receivedRevision = 0;
}

final class _PaymentPlanEditorState extends State<PaymentPlanEditor> {
  final _rows = <_PaymentDraft>[];
  int _nextId = 0;
  bool _initialized = false;
  bool _invalid = false;

  bool get _split => _rows.length > 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    if (widget.total.minorUnits > 0) {
      _rows.add(
        _PaymentDraft(
          _nextId++,
          widget.allowCash ? PaymentKind.cash : PaymentKind.debitCard,
          '',
        ),
      );
    }
  }

  String _editable(Money amount) => amount.toDecimalString().replaceAll(
    '.',
    MoneyDisplay.of(context).decimalSeparator,
  );

  Money _parse(String input) {
    final display = MoneyDisplay.of(context);
    final decimal = RegExp.escape(display.decimalSeparator);
    final group = RegExp.escape(display.groupSeparator);
    final raw = input.trim();
    // Accept only the selected locale's grouping and decimal separator.
    // Never reinterpret an ambiguous separator using another locale.
    final pattern = '^\\d+(?:$decimal\\d+)?\$';
    final grouped = '^\\d{1,3}(?:$group\\d{3})+(?:$decimal\\d+)?\$';
    if (raw.length > 32 ||
        (!RegExp(pattern).hasMatch(raw) && !RegExp(grouped).hasMatch(raw))) {
      throw const FormatException('Invalid payment amount');
    }
    return Money.fromDecimal(
      raw
          .replaceAll(display.groupSeparator, '')
          .replaceAll(display.decimalSeparator, '.'),
      widget.total.currency,
    );
  }

  Money _applied(_PaymentDraft row) =>
      _split ? _parse(row.applied) : widget.total;

  List<PaymentInput> _inputs() => [
    for (final row in _rows)
      PaymentInput(
        kind: row.kind,
        applied: _applied(row),
        received: row.kind == PaymentKind.cash ? _parse(row.received) : null,
        reference: row.kind == PaymentKind.cash ? null : row.reference,
      ),
  ];

  void _prepare() {
    if (widget.busy) return;
    try {
      final inputs = _inputs();
      PaymentEngine.settle(widget.total, inputs);
      widget.onPrepare(inputs);
    } on Object {
      setState(() => _invalid = true);
    }
  }

  // Credit is an explicit alternative, never an implicit underpayment.
  ({List<PaymentInput> inputs, Money debt})? _creditPlan() {
    if (widget.onCredit == null) return null;
    try {
      final inputs = <PaymentInput>[];
      var paid = Money(0, widget.total.currency);
      for (final row in _rows) {
        var applied = _applied(row);
        final received = row.kind == PaymentKind.cash
            ? _parse(row.received)
            : null;
        if (received != null && received.minorUnits < applied.minorUnits) {
          applied = received;
        }
        if (applied.minorUnits == 0) continue;
        inputs.add(
          PaymentInput(
            kind: row.kind,
            applied: applied,
            received: received,
            reference: row.kind == PaymentKind.cash ? null : row.reference,
          ),
        );
        paid = paid + applied;
      }
      final debt = widget.total - paid;
      if (debt.minorUnits <= 0) return null;
      PaymentEngine.settle(paid, inputs);
      return (inputs: inputs, debt: debt);
    } on Object {
      return null;
    }
  }

  Money? _remaining() {
    try {
      var value = widget.total;
      for (final row in _rows) {
        // Empty allocations are unassigned, not zero-value payments.
        if (_split && row.applied.trim().isEmpty) continue;
        value = value - _applied(row);
      }
      return value;
    } on Object {
      return null;
    }
  }

  Money? _change(_PaymentDraft row) {
    try {
      return _parse(row.received) - _applied(row);
    } on Object {
      return null;
    }
  }

  void _add() {
    final remaining = _remaining();
    _edit(() {
      if (!_split) {
        // Make both allocations explicit rather than leaving the first row
        // with the entire total and accidentally creating an overpayment.
        _rows.single.applied = '';
        _rows.single.received = '';
        _rows.single.receivedRevision++;
      }
      _rows.add(
        _PaymentDraft(
          _nextId++,
          PaymentKind.debitCard,
          remaining != null && remaining.minorUnits > 0
              ? _editable(remaining)
              : '',
        ),
      );
    });
  }

  void _edit(VoidCallback edit) => setState(() {
    edit();
    _invalid = false;
  });

  void _selectKind(_PaymentDraft row, PaymentKind kind) {
    if (row.kind == kind) return;
    _edit(() {
      row.kind = kind;
      row.received = '';
      row.receivedRevision++;
      row.reference = '';
    });
  }

  bool _canUseCash(_PaymentDraft row) =>
      widget.allowCash &&
      !_rows.any((other) => other != row && other.kind == PaymentKind.cash);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final theme = Theme.of(context);
    final remaining = _remaining();
    final credit = _creditPlan();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_rows.isNotEmpty) ...[
          Text(l10n.paymentMethod, style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
        ],
        for (final row in _rows) ...[
          if (_split)
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<PaymentKind>(
                    key: ValueKey('payment-kind-${row.id}'),
                    initialValue: row.kind,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.paymentMethod),
                    items: [
                      for (final kind in PaymentKind.values)
                        if (kind != PaymentKind.cash || _canUseCash(row))
                          DropdownMenuItem(
                            value: kind,
                            child: Text(paymentKindLabel(l10n, kind)),
                          ),
                    ],
                    onChanged: widget.busy
                        ? null
                        : (kind) {
                            if (kind != null) _selectKind(row, kind);
                          },
                  ),
                ),
                IconButton(
                  tooltip: l10n.paymentRemove,
                  onPressed: widget.busy
                      ? null
                      : () => _edit(() => _rows.remove(row)),
                  icon: const Icon(Icons.close),
                ),
              ],
            )
          else
            PaymentMethodPicker(
              selected: row.kind,
              allowCash: _canUseCash(row),
              enabled: !widget.busy,
              onSelected: (kind) => _selectKind(row, kind),
            ),
          const SizedBox(height: 16),
          if (_split) ...[
            TextFormField(
              key: ValueKey('payment-applied-${row.id}'),
              initialValue: row.applied,
              enabled: !widget.busy,
              maxLength: 32,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.paymentApplied,
                prefixText: '${money.symbol(widget.total.currency)} ',
                counterText: '',
              ),
              onChanged: (value) => _edit(() => row.applied = value),
            ),
            const SizedBox(height: 12),
          ],
          if (row.kind == PaymentKind.cash) ...[
            TextFormField(
              key: ValueKey(
                'payment-received-${row.id}-${row.receivedRevision}',
              ),
              initialValue: row.received,
              enabled: !widget.busy,
              maxLength: 32,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.paymentReceived,
                prefixText: '${money.symbol(widget.total.currency)} ',
                counterText: '',
              ),
              style: theme.textTheme.titleLarge,
              onChanged: (value) => _edit(() => row.received = value),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.busy || (_split && row.applied.trim().isEmpty)
                    ? null
                    : () => _edit(() {
                        row.received = _split
                            ? row.applied
                            : _editable(widget.total);
                        row.receivedRevision++;
                      }),
                child: Text(l10n.paymentExact),
              ),
            ),
            if (row.received.trim().isNotEmpty)
              _CashBalance(change: _change(row)),
          ] else
            TextFormField(
              key: ValueKey('payment-reference-${row.id}-${row.kind.name}'),
              initialValue: row.reference,
              enabled: !widget.busy,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: l10n.paymentReference,
                helperText: l10n.paymentReferenceHint,
                helperMaxLines: 3,
                counterText: '',
              ),
              onChanged: (value) => _edit(() => row.reference = value),
            ),
          const SizedBox(height: 16),
          if (_split) const Divider(),
        ],
        if (widget.total.minorUnits > 0 && _rows.length < widget.maxPayments)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('payment-split'),
              onPressed: widget.busy ? null : _add,
              icon: const Icon(Icons.add),
              label: Text(_split ? l10n.paymentAdd : l10n.paymentSplit),
            ),
          ),
        if (_split && remaining != null)
          Text(
            '${remaining.minorUnits < 0 ? l10n.paymentExcess : l10n.paymentRemaining}: '
            '${money.format(remaining)}',
            style: theme.textTheme.titleMedium,
          ),
        if (credit != null) ...[
          const SizedBox(height: 8),
          Text('${l10n.checkoutCreditDue}: ${money.format(credit.debt)}'),
          OutlinedButton.icon(
            key: const Key('checkout-credit'),
            onPressed: widget.busy
                ? null
                : () => widget.onCredit!(credit.inputs, credit.debt),
            icon: const Icon(Icons.person_outline),
            label: Text(
              !widget.hasCustomer
                  ? l10n.checkoutChooseCreditCustomer
                  : credit.inputs.isEmpty
                  ? l10n.checkoutRegisterCredit
                  : l10n.checkoutCreditAction,
            ),
          ),
        ],
        if (_invalid) ...[
          const SizedBox(height: 8),
          Text(
            l10n.paymentInvalid,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        Text(l10n.checkoutPlanHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('checkout-prepare'),
          onPressed: widget.busy || credit != null ? null : _prepare,
          child: Text(l10n.checkoutPrepare),
        ),
      ],
    );
  }
}

/// Shows a balance only after the operator has entered a tender amount.
final class _CashBalance extends StatelessWidget {
  const _CashBalance({required this.change});

  final Money? change;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final theme = Theme.of(context);
    final value = change;
    if (value == null) return const SizedBox.shrink();
    final short = value.minorUnits < 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Text(
        value.minorUnits == 0
            ? l10n.paymentExactReceived
            : '${short ? l10n.paymentShortfall : l10n.paymentChange}: '
                  '${money.format(short ? value.times(-1) : value)}',
        key: const Key('payment-cash-balance'),
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: short ? theme.colorScheme.error : theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}
