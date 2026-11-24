import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_payments.dart';
import 'payment_kind_label.dart';

/// Input fields own only transient strings. PaymentEngine is the authority
/// for settlement; no floating point, locale-dependent guesses or bank calls.
final class PaymentPlanEditor extends StatefulWidget {
  const PaymentPlanEditor({
    required this.total,
    required this.busy,
    required this.onPrepare,
    this.allowCash = true,
    this.maxPayments = PaymentEngine.maxPayments,
    super.key,
  });

  final Money total;
  final bool busy;
  final ValueChanged<List<PaymentInput>> onPrepare;
  final bool allowCash;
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
          _editable(widget.total),
        ),
      );
    }
  }

  String _editable(Money amount) => amount.toDecimalString().replaceAll(
    '.',
    MoneyDisplay.of(context).decimalSeparator,
  );

  Money _parse(String input) {
    // No grouping separators or alternate decimal symbols: 1,000 must never
    // ambiguously mean one or one thousand units at a cash register.
    final separator = MoneyDisplay.of(context).decimalSeparator;
    final raw = input.trim();
    if (raw.length > 32 ||
        !RegExp('^\\d+(?:${RegExp.escape(separator)}\\d+)?\$').hasMatch(raw)) {
      throw const FormatException('Invalid payment amount');
    }
    return Money.fromDecimal(
      raw.replaceAll(separator, '.'),
      widget.total.currency,
    );
  }

  List<PaymentInput> _inputs() => [
    for (final row in _rows)
      PaymentInput(
        kind: row.kind,
        applied: _parse(row.applied),
        received: row.kind == PaymentKind.cash ? _parse(row.received) : null,
        reference: row.kind == PaymentKind.cash ? null : row.reference,
      ),
  ];

  void _prepare() {
    try {
      final inputs = _inputs();
      PaymentEngine.settle(widget.total, inputs);
      widget.onPrepare(inputs);
    } on Object {
      setState(() => _invalid = true);
    }
  }

  Money? _remaining() {
    try {
      var value = widget.total;
      for (final row in _rows) {
        value = value - _parse(row.applied);
      }
      return value;
    } on Object {
      return null;
    }
  }

  Money? _change(_PaymentDraft row) {
    try {
      final change = _parse(row.received) - _parse(row.applied);
      return change;
    } on Object {
      return null;
    }
  }

  void _add() {
    final remaining = _remaining();
    setState(() {
      _rows.add(
        _PaymentDraft(
          _nextId++,
          PaymentKind.debitCard,
          remaining != null && remaining.minorUnits > 0
              ? _editable(remaining)
              : '',
        ),
      );
      _invalid = false;
    });
  }

  void _edit(VoidCallback edit) => setState(() {
    edit();
    _invalid = false;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final theme = Theme.of(context);
    final remaining = _remaining();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.checkoutPlanHint),
        for (final row in _rows) ...[
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DropdownButtonFormField<PaymentKind>(
                  key: ValueKey('payment-kind-${row.id}'),
                  initialValue: row.kind,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.paymentMethod),
                  items: [
                    for (final kind in PaymentKind.values)
                      if (widget.allowCash || kind != PaymentKind.cash)
                        DropdownMenuItem(
                          value: kind,
                          child: Text(paymentKindLabel(l10n, kind)),
                        ),
                  ],
                  onChanged: widget.busy
                      ? null
                      : (kind) {
                          if (kind != null) _edit(() => row.kind = kind);
                        },
                ),
              ),
              if (_rows.length > 1)
                IconButton(
                  tooltip: l10n.paymentRemove,
                  onPressed: widget.busy
                      ? null
                      : () => _edit(() => _rows.remove(row)),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey('payment-applied-${row.id}'),
            initialValue: row.applied,
            enabled: !widget.busy,
            maxLength: 32,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.paymentApplied,
              suffixText: widget.total.currency.code,
              counterText: '',
            ),
            onChanged: (value) => _edit(() => row.applied = value),
          ),
          if (row.kind == PaymentKind.cash) ...[
            const SizedBox(height: 8),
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
                suffixText: widget.total.currency.code,
                counterText: '',
              ),
              onChanged: (value) => _edit(() => row.received = value),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.busy
                    ? null
                    : () => _edit(() {
                        row.received = row.applied;
                        row.receivedRevision++;
                      }),
                child: Text(l10n.paymentExact),
              ),
            ),
            if (_change(row) case final change?)
              Text(
                '${change.minorUnits < 0 ? l10n.paymentShortfall : l10n.paymentChange}: '
                '${money.format(change.minorUnits < 0 ? change.times(-1) : change)}',
                style: theme.textTheme.titleMedium,
              ),
          ] else ...[
            const SizedBox(height: 8),
            TextFormField(
              key: ValueKey('payment-reference-${row.id}'),
              initialValue: row.reference,
              enabled: !widget.busy,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: l10n.paymentReference,
                helperText: l10n.paymentReferenceHint,
                helperMaxLines: 3,
              ),
              onChanged: (value) => _edit(() => row.reference = value),
            ),
          ],
          const SizedBox(height: 8),
          const Divider(),
        ],
        if (widget.total.minorUnits > 0 && _rows.length < widget.maxPayments)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.busy ? null : _add,
              icon: const Icon(Icons.add),
              label: Text(l10n.paymentAdd),
            ),
          ),
        if (remaining != null)
          Text(
            '${remaining.minorUnits < 0 ? l10n.paymentExcess : l10n.paymentRemaining}: '
            '${money.format(remaining)}',
            style: theme.textTheme.titleMedium,
          ),
        if (_invalid) ...[
          const SizedBox(height: 8),
          Text(
            l10n.paymentInvalid,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('checkout-prepare'),
          onPressed: widget.busy ? null : _prepare,
          child: Text(l10n.checkoutPrepare),
        ),
      ],
    );
  }
}
