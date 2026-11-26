import 'package:material_ui/material_ui.dart';

import '../../../core/presentation/money_display.dart';
import '../../../core/domain/quantity.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/draft_cart.dart';
import '../domain/price_calculation.dart';

/// Changes are submitted as one value; closing the dialog without saving does
/// not mutate the draft. The parent validates the complete cart afterwards.
final class CartLineAdjustment {
  const CartLineAdjustment({required this.quantity, required this.discount});

  final int quantity;
  final DiscountRate discount;
}

final class CartLineAdjustmentDialog extends StatefulWidget {
  const CartLineAdjustmentDialog({
    required this.line,
    this.allowDiscount = true,
    super.key,
  });

  final DraftCartLine line;
  final bool allowDiscount;

  @override
  State<CartLineAdjustmentDialog> createState() =>
      _CartLineAdjustmentDialogState();
}

final class _CartLineAdjustmentDialogState
    extends State<CartLineAdjustmentDialog> {
  late final TextEditingController _quantity;
  late final TextEditingController _discount;
  String? _error;

  @override
  void initState() {
    super.initState();
    _quantity = TextEditingController(
      text: widget.line.exactQuantity.toDecimalString(),
    );
    _discount = TextEditingController(
      text: widget.line.discount.toDecimalString(),
    );
  }

  @override
  void dispose() {
    _quantity.dispose();
    _discount.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      final quantity = ExactQuantity.parse(
        _quantity.text,
        widget.line.unit,
      ).steps;
      final discount = widget.allowDiscount
          ? DiscountRate.parse(_discount.text)
          : widget.line.discount;
      final gross = PricingMath.extendedPrice(
        widget.line.unitPrice,
        ExactQuantity(quantity, widget.line.unit),
      );
      PricingMath.percentage(gross, discount);
      Navigator.of(context)
          .pop(CartLineAdjustment(quantity: quantity, discount: discount));
    } on FormatException {
      setState(
        () => _error = AppLocalizations.of(context)!.invalidCartAdjustment,
      );
    } on RangeError {
      setState(
        () => _error = AppLocalizations.of(context)!.invalidCartAdjustment,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.editCartLine),
      content: SizedBox(
        width: 370,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.line.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(
              MoneyDisplay.of(context).format(widget.line.unitPrice),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('edit-line-quantity'),
              controller: _quantity,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: widget.line.unit != QuantityUnit.each,
              ),
              textInputAction: widget.allowDiscount
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: widget.allowDiscount ? null : (_) => _submit(),
              decoration: InputDecoration(
                labelText: widget.line.unit == QuantityUnit.each
                    ? l10n.quantityUnits
                    : l10n.measuredQuantity(widget.line.unit.symbol),
                helperText: widget.line.unit == QuantityUnit.each
                    ? null
                    : l10n.quantityPrecisionHint,
              ),
            ),
            if (widget.allowDiscount) ...[
              const SizedBox(height: 12),
              TextField(
                key: const Key('edit-line-discount'),
                controller: _discount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l10n.lineDiscountPercent,
                  suffixText: '%',
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('save-line-adjustment'),
          onPressed: _submit,
          child: Text(l10n.applyChanges),
        ),
      ],
    );
  }
}

final class CartDiscountDialog extends StatefulWidget {
  const CartDiscountDialog({required this.initial, super.key});

  final DiscountRate initial;

  @override
  State<CartDiscountDialog> createState() => _CartDiscountDialogState();
}

final class _CartDiscountDialogState extends State<CartDiscountDialog> {
  late final TextEditingController _percent;
  String? _error;

  @override
  void initState() {
    super.initState();
    _percent = TextEditingController(text: widget.initial.toDecimalString());
  }

  @override
  void dispose() {
    _percent.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      Navigator.of(context).pop(DiscountRate.parse(_percent.text));
    } on FormatException {
      setState(
        () => _error = AppLocalizations.of(context)!.invalidDiscountPercent,
      );
    } on RangeError {
      setState(
        () => _error = AppLocalizations.of(context)!.invalidDiscountPercent,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.orderDiscount),
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.orderDiscountHint),
            const SizedBox(height: 14),
            TextField(
              key: const Key('edit-order-discount'),
              autofocus: true,
              controller: _percent,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.discountPercent,
                suffixText: '%',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('save-order-discount'),
          onPressed: _submit,
          child: Text(l10n.applyChanges),
        ),
      ],
    );
  }
}
