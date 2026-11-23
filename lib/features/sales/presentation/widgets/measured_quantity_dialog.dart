import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/quantity.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Exact measured input for barcode scanners and manual catalog additions.
final class MeasuredQuantityDialog extends StatefulWidget {
  const MeasuredQuantityDialog({required this.unit, super.key});

  final QuantityUnit unit;

  @override
  State<MeasuredQuantityDialog> createState() => _MeasuredQuantityDialogState();
}

final class _MeasuredQuantityDialogState extends State<MeasuredQuantityDialog> {
  final _controller = TextEditingController(text: '0.250');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      Navigator.of(context)
          .pop(ExactQuantity.parse(_controller.text, widget.unit));
    } on FormatException {
      _showValidationError();
    } on RangeError {
      _showValidationError();
    }
  }

  void _showValidationError() {
    setState(
      () => _error = AppLocalizations.of(context)!.invalidCartAdjustment,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.enterMeasuredQuantity),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('measured-add-quantity'),
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.measuredQuantity(widget.unit.symbol),
                helperText: l10n.quantityPrecisionHint,
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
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
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.addToCart)),
      ],
    );
  }
}
