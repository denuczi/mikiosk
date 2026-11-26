import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/product_image_view.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../core/presentation/quantity_unit_label.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/barcode_labels.dart';

final class ProductEditorFields extends StatelessWidget {
  const ProductEditorFields({
    required this.name,
    required this.price,
    required this.cost,
    required this.barcode,
    required this.stock,
    required this.stockEditable,
    required this.priceFocus,
    required this.unit,
    required this.categoryLabel,
    required this.active,
    required this.enabled,
    required this.currencySymbol,
    required this.availableWidth,
    required this.onUnitChanged,
    required this.onActiveChanged,
    required this.onChooseCategory,
    super.key,
  });

  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController cost;
  final TextEditingController barcode;
  final TextEditingController stock;
  final bool stockEditable;
  final FocusNode priceFocus;
  final QuantityUnit unit;
  final String categoryLabel;
  final bool active;
  final bool enabled;
  final String currencySymbol;
  final double availableWidth;
  final ValueChanged<QuantityUnit?> onUnitChanged;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onChooseCategory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wide =
        availableWidth >=
        490 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 3);
    final nameField = TextField(
      key: const Key('product-name'),
      controller: name,
      autofocus: true,
      enabled: enabled,
      maxLength: 120,
      buildCounter: _nameCounter,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => priceFocus.requestFocus(),
      decoration: const InputDecoration(),
    );
    final priceField = TextField(
      key: const Key('product-price'),
      controller: price,
      focusNode: priceFocus,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
      decoration: InputDecoration(suffixText: currencySymbol),
    );
    final costField = TextField(
      key: const Key('product-cost'),
      controller: cost,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
      decoration: InputDecoration(suffixText: currencySymbol),
    );
    final unitField = DropdownButtonFormField<QuantityUnit>(
      key: const Key('product-unit-picker'),
      initialValue: unit,
      isExpanded: true,
      decoration: const InputDecoration(),
      items: [
        for (final value in QuantityUnit.values)
          DropdownMenuItem(
            value: value,
            child: Text(quantityUnitLabel(value, l10n)),
          ),
      ],
      onChanged: enabled ? onUnitChanged : null,
    );
    final barcodeField = TextField(
      key: const Key('product-barcode'),
      controller: barcode,
      enabled: enabled,
      maxLength: 64,
      buildCounter: _barcodeCounter,
      decoration: InputDecoration(
        hintText: l10n.barcodeExample,
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: barcode,
          builder: (context, value, child) => IconButton(
            key: const Key('product-generate-barcode'),
            tooltip: l10n.labelsGenerateCode,
            onPressed: enabled && value.text.trim().isEmpty
                ? () => barcode.text = newInternalBarcode()
                : null,
            icon: const Icon(Icons.barcode_reader),
          ),
        ),
      ),
    );
    final priceControl = _FieldLabel(
      label: l10n.sellingPrice,
      child: priceField,
    );
    final costControl = _FieldLabel(
      label: l10n.productCostOptional,
      child: costField,
    );
    final unitControl = _FieldLabel(label: l10n.sellingUnit, child: unitField);
    final barcodeControl = _FieldLabel(
      label: l10n.barcodeOptional,
      child: barcodeField,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldLabel(label: l10n.productName, child: nameField),
        const SizedBox(height: 18),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: priceControl),
              const SizedBox(width: 16),
              Expanded(child: costControl),
            ],
          )
        else ...[
          priceControl,
          const SizedBox(height: 16),
          costControl,
        ],
        const SizedBox(height: 8),
        Text(
          l10n.productCostHelp,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: unitControl),
              const SizedBox(width: 16),
              Expanded(child: barcodeControl),
            ],
          )
        else ...[
          unitControl,
          const SizedBox(height: 16),
          barcodeControl,
        ],
        const SizedBox(height: 18),
        _FieldLabel(
          label: l10n.categoryOptional,
          child: Semantics(
            button: true,
            child: InkWell(
              key: const Key('product-category-picker'),
              borderRadius: BorderRadius.circular(12),
              onTap: enabled ? onChooseCategory : null,
              child: InputDecorator(
                decoration: const InputDecoration(
                  suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                ),
                child: Text(
                  categoryLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
        // Existing stock belongs exclusively to Inventory. The save contract
        // already passes null for edits, so this is a presentation-only change.
        if (stockEditable) ...[
          const SizedBox(height: 18),
          _FieldLabel(
            label: l10n.productInitialStock,
            child: TextField(
              key: const Key('product-stock'),
              controller: stock,
              enabled: enabled,
              keyboardType: TextInputType.numberWithOptions(
                decimal: unit != QuantityUnit.each,
              ),
              decoration: InputDecoration(
                suffixText: unit == QuantityUnit.each
                    ? l10n.unitEach
                    : unit.symbol,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        const Divider(height: 1),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          key: const Key('product-availability'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.activeProduct),
          value: active,
          onChanged: enabled ? onActiveChanged : null,
        ),
      ],
    );
  }
}

/// External, wrapping labels are never clipped by the input's floating label.
final class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(label, style: Theme.of(context).textTheme.labelLarge),
      ),
      const SizedBox(height: 6),
      Semantics(label: label, child: child),
    ],
  );
}

final class ProductEditorImagePanel extends StatelessWidget {
  const ProductEditorImagePanel({
    super.key,
    required this.imagePath,
    required this.busy,
    required this.compact,
    required this.error,
    required this.onSelect,
    required this.onRemove,
  });

  final String? imagePath;
  final bool busy;
  final bool compact;
  final String? error;
  final VoidCallback onSelect;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final preview = Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: compact
          ? ProductImageView(
              key: const Key('product-image-preview'),
              imagePath: imagePath,
              width: 88,
              height: 88,
              fit: BoxFit.contain,
            )
          : AspectRatio(
              aspectRatio: 4 / 3,
              child: LayoutBuilder(
                builder: (context, constraints) => ProductImageView(
                  key: const Key('product-image-preview'),
                  imagePath: imagePath,
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  fit: BoxFit.contain,
                ),
              ),
            ),
    );
    final actions = <Widget>[
      if (imagePath == null)
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            key: const Key('product-image-select'),
            onPressed: busy ? null : onSelect,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 19),
            label: Text(l10n.addImage),
          ),
        )
      else
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              key: const Key('product-image-select'),
              onPressed: busy ? null : onSelect,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: Text(l10n.changeImage),
            ),
            TextButton.icon(
              key: const Key('product-image-remove'),
              onPressed: busy ? null : onRemove,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(l10n.removeImage),
            ),
          ],
        ),
      if (busy)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(l10n.imageProcessing)),
          ],
        )
      else if (error != null)
        Text(
          error!,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        )
      else if (imagePath == null)
        Text(
          l10n.imageFormatHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
    ];
    final panel = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.productImage, style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
          if (compact) Center(child: preview) else preview,
          const SizedBox(height: 12),
          ...actions,
        ],
      ),
    );
    return panel;
  }
}

final class ProductEditorErrorBanner extends StatelessWidget {
  const ProductEditorErrorBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colors.errorContainer,
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: colors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

Widget? _nameCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) {
  if (currentLength < 100) return null;
  return Text(
    '$currentLength/${maxLength ?? 120}',
    style: Theme.of(context).textTheme.bodySmall,
  );
}

Widget? _barcodeCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) {
  if (currentLength < 56) return null;
  return Text(
    '$currentLength/${maxLength ?? 64}',
    style: Theme.of(context).textTheme.bodySmall,
  );
}
