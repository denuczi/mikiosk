import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../app/widgets/product_image_view.dart';
import '../../../core/domain/quantity.dart';
import '../../../core/presentation/money_display.dart';
import '../../../core/presentation/quantity_unit_label.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/barcode_labels.dart';
import '../domain/catalog_models.dart';
import '../domain/product_image.dart';
import '../domain/stock_quantity.dart';

/// A product can be created without a barcode, category or photograph.
/// The only mandatory merchant inputs are name and selling price.
final class ProductEditorDialog extends ConsumerStatefulWidget {
  const ProductEditorDialog({super.key, this.existing});

  final CatalogItem? existing;

  @override
  ConsumerState<ProductEditorDialog> createState() =>
      _ProductEditorDialogState();
}

final class _ProductEditorDialogState
    extends ConsumerState<ProductEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _cost;
  late final TextEditingController _barcode;
  late final TextEditingController _stock;
  final FocusNode _priceFocus = FocusNode();
  String? _categoryId;
  bool _active = true;
  QuantityUnit _unit = QuantityUnit.each;
  bool _saving = false;
  bool _priceLocalized = false;
  String? _error;

  /// A newly imported image that is not persisted yet. It is discarded when
  /// the editor closes without saving.
  String? _pendingImagePath;
  bool _removeSavedImage = false;
  bool _imageBusy = false;
  String? _imageError;
  Future<void> Function(String?)? _discardImage;

  String? get _displayImagePath =>
      _pendingImagePath ??
      (_removeSavedImage ? null : widget.existing?.imagePath);

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _name = TextEditingController(text: item?.name ?? '');
    _price = TextEditingController(text: item?.price.toDecimalString() ?? '');
    _cost = TextEditingController(text: item?.cost?.toDecimalString() ?? '');
    _barcode = TextEditingController(text: item?.barcode ?? '');
    _categoryId = item?.categoryId;
    _active = item?.isActive ?? true;
    _unit = item?.unit ?? QuantityUnit.each;
    _stock = TextEditingController(
      text: StockQuantity.decimal(item?.stockSteps ?? 0, _unit),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_priceLocalized) {
      _priceLocalized = true;
      _stock.text = _stock.text.replaceAll(
        '.',
        MoneyDisplay.of(context).decimalSeparator,
      );
      if (widget.existing case final existing?) {
        _price.text = MoneyDisplay.of(context).formatNumber(existing.price);
        if (existing.cost case final cost?) {
          _cost.text = MoneyDisplay.of(context).formatNumber(cost);
        }
      }
    }
  }

  @override
  void dispose() {
    // A save in progress may already have committed the pending reference.
    // Leaving one file for the orphan sweep is safer than deleting it.
    if (!_saving) {
      final pending = _pendingImagePath;
      final discard = _discardImage;
      _pendingImagePath = null;
      if (pending != null && discard != null) {
        unawaited(discard(pending));
      }
    }
    _name.dispose();
    _price.dispose();
    _cost.dispose();
    _barcode.dispose();
    _stock.dispose();
    _priceFocus.dispose();
    super.dispose();
  }

  String _imageMessage(AppLocalizations l10n, ProductImageErrorCode code) =>
      switch (code) {
        ProductImageErrorCode.unsupportedFormat => l10n.imageUnsupportedFormat,
        ProductImageErrorCode.fileTooLarge => l10n.imageTooLarge,
        ProductImageErrorCode.imageTooLarge => l10n.imageTooManyPixels,
        ProductImageErrorCode.invalidImage => l10n.imageInvalid,
        ProductImageErrorCode.unreadableFile => l10n.imageUnreadable,
        ProductImageErrorCode.storageFailure => l10n.imageStorageFailed,
      };

  String _catalogMessage(AppLocalizations l10n, CatalogErrorCode code) =>
      switch (code) {
        CatalogErrorCode.invalidName => l10n.invalidProductName,
        CatalogErrorCode.invalidPrice => l10n.invalidProductPrice,
        CatalogErrorCode.invalidCost => l10n.invalidProductCost,
        CatalogErrorCode.invalidBarcode => l10n.invalidProductBarcode,
        CatalogErrorCode.duplicateBarcode => l10n.duplicateBarcode,
        CatalogErrorCode.staleRecord => l10n.productChangedElsewhere,
        CatalogErrorCode.invalidCategory => l10n.invalidProductCategory,
        CatalogErrorCode.categoryHasProducts => l10n.categoryHasProducts,
        CatalogErrorCode.invalidStock => l10n.invalidStock,
        CatalogErrorCode.stockUnitChange => l10n.stockUnitChange,
        CatalogErrorCode.stockReserved => l10n.stockReserved,
      };

  Future<void> _chooseCategory(List<ProductCategory> categories) async {
    final selection = await showDialog<CategorySelection>(
      context: context,
      builder: (context) => CategoryPickerDialog(
        categories: categories,
        selectedCategoryId: _categoryId,
        forProduct: true,
      ),
    );
    if (selection != null && mounted) {
      setState(() => _categoryId = selection.categoryId);
    }
  }

  Future<void> _selectImage() async {
    if (_imageBusy || _saving) return;
    final l10n = AppLocalizations.of(context)!;
    var selectedSource = false;
    setState(() {
      _imageBusy = true;
      _imageError = null;
    });
    try {
      final sourcePath = await ref
          .read(productImagePickerProvider)
          .pickImagePath();
      if (!mounted || sourcePath == null) return;
      selectedSource = true;
      final store = await ref.read(productImageStoreProvider.future);
      if (!mounted) return;
      _discardImage = store.discard;
      final imported = await store.importFile(sourcePath);
      if (!mounted) {
        await store.discard(imported);
        return;
      }
      final previous = _pendingImagePath;
      setState(() {
        _pendingImagePath = imported;
        _removeSavedImage = false;
        _imageError = null;
      });
      if (previous != null && previous != imported) {
        unawaited(store.discard(previous));
      }
    } on ProductImageException catch (error) {
      if (mounted) {
        setState(() => _imageError = _imageMessage(l10n, error.code));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _imageError = selectedSource
              ? l10n.imageStorageFailed
              : l10n.imageSelectionFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _imageBusy = false);
    }
  }

  Future<void> _removeImage() async {
    if (_imageBusy || _saving) return;
    final pending = _pendingImagePath;
    final hadSavedImage = widget.existing?.imagePath != null;
    setState(() {
      _pendingImagePath = null;
      _removeSavedImage = hadSavedImage;
      _imageError = null;
    });
    final discard = _discardImage;
    if (pending != null && discard != null) {
      await discard(pending);
    }
  }

  Future<void> _save() async {
    if (_saving || _imageBusy) return;
    final strings = AppLocalizations.of(context)!;
    final desiredImage =
        _pendingImagePath ??
        (_removeSavedImage ? null : widget.existing?.imagePath);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // Snapshot form values and context-dependent settings before any async gap.
      final moneyDisplay = MoneyDisplay.of(context);
      final currency = ref.read(countryPackProvider).currency;
      final String cost;
      try {
        cost = _cost.text.trim().isEmpty
            ? ''
            : moneyDisplay.canonicalPrice(_cost.text, currency);
      } on FormatException {
        throw const CatalogException(CatalogErrorCode.invalidCost);
      }
      final input = ProductInput(
        name: _name.text,
        price: moneyDisplay.canonicalPrice(_price.text, currency),
        cost: cost,
        categoryId: _categoryId,
        barcode: _barcode.text,
        isActive: _active,
        unit: _unit,
        imagePath: desiredImage,
        stock: widget.existing == null ? _stock.text : null,
      );
      final commands = await ref.read(catalogCommandsProvider.future);
      if (!mounted) return;
      if (widget.existing case final existing?) {
        await commands.update(existing, input);
      } else {
        await commands.create(input);
      }
      // The committed image is no longer an editor-owned temporary asset.
      // Superseded saved files are reclaimed by the reference-aware sweep,
      // not by the UI, which cannot know whether another product uses them.
      _pendingImagePath = null;
      _removeSavedImage = false;
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CatalogException catch (error) {
      if (mounted) {
        setState(() => _error = _catalogMessage(strings, error.code));
      }
    } on FormatException {
      if (mounted) setState(() => _error = strings.invalidProductPrice);
    } catch (_) {
      if (mounted) setState(() => _error = strings.catalogSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _cancel() {
    if (_saving) return;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories =
        ref.watch(catalogCategoriesProvider).value ?? const <ProductCategory>[];
    final chosenCategory =
        categories.any((category) => category.id == _categoryId)
        ? categories.firstWhere((category) => category.id == _categoryId)
        : null;
    final viewport = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(940.0, math.max(280.0, viewport.width - 32));
    final title = widget.existing == null ? l10n.addProduct : l10n.editProduct;
    final primaryLabel = widget.existing == null
        ? l10n.addProduct
        : l10n.saveProductChanges;
    return PopScope(
      canPop: !_saving,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): _cancel,
        },
        child: Focus(
          autofocus: false,
          child: Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: dialogWidth,
                maxHeight: viewport.height - 48,
              ),
              child: SizedBox(
                width: dialogWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            key: const Key('product-editor-close'),
                            tooltip: l10n.close,
                            onPressed: _saving ? null : _cancel,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final textScale = MediaQuery.textScalerOf(context)
                                .scale(1);
                            final twoColumns =
                                constraints.maxWidth >=
                                770 * textScale.clamp(1, 2);
                            final fields = _EditorFields(
                              name: _name,
                              price: _price,
                              cost: _cost,
                              barcode: _barcode,
                              stock: _stock,
                              stockEditable: widget.existing == null,
                              priceFocus: _priceFocus,
                              unit: _unit,
                              categoryLabel:
                                  chosenCategory?.name ?? l10n.noCategory,
                              active: _active,
                              enabled: !_saving,
                              currencySymbol: MoneyDisplay.of(
                                context,
                              ).symbol(ref.watch(countryPackProvider).currency),
                              availableWidth: twoColumns
                                  ? constraints.maxWidth - 264
                                  : constraints.maxWidth,
                              onUnitChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    // A zero count has no unit-specific precision.
                                    if (RegExp(r'^0+(?:[.,]0+)?$')
                                        .hasMatch(_stock.text.trim())) {
                                      _stock.text = '0';
                                    }
                                    // A cost per kg must never become a cost per piece.
                                    if (_unit != value) {
                                      _cost.clear();
                                    }
                                    _unit = value;
                                  });
                                }
                              },
                              onActiveChanged: (value) {
                                setState(() => _active = value);
                              },
                              onChooseCategory: () =>
                                  _chooseCategory(categories),
                            );
                            final image = _ImagePanel(
                              imagePath: _displayImagePath,
                              busy: _imageBusy,
                              compact: !twoColumns,
                              error: _imageError,
                              onSelect: _selectImage,
                              onRemove: _removeImage,
                            );
                            if (!twoColumns) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  fields,
                                  const SizedBox(height: 20),
                                  image,
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: fields),
                                const SizedBox(width: 24),
                                SizedBox(width: 240, child: image),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    if (_error != null) _ErrorBanner(message: _error!),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          TextButton(
                            key: const Key('product-cancel'),
                            onPressed: _saving ? null : _cancel,
                            child: Text(l10n.cancel),
                          ),
                          FilledButton(
                            key: const Key('product-save'),
                            onPressed: _saving || _imageBusy ? null : _save,
                            child: _saving
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(l10n.saving),
                                    ],
                                  )
                                : Text(primaryLabel),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _EditorFields extends StatelessWidget {
  const _EditorFields({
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

final class _ImagePanel extends StatelessWidget {
  const _ImagePanel({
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

final class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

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

final class CategoryEditorDialog extends ConsumerStatefulWidget {
  const CategoryEditorDialog({this.existing, super.key});

  final ProductCategory? existing;

  @override
  ConsumerState<CategoryEditorDialog> createState() =>
      _CategoryEditorDialogState();
}

final class _CategoryEditorDialogState
    extends ConsumerState<CategoryEditorDialog> {
  late final TextEditingController _controller;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final commands = await ref.read(catalogCommandsProvider.future);
      if (widget.existing case final category?) {
        await commands.renameCategory(category, _controller.text);
      } else {
        await commands.addCategory(_controller.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on CatalogException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.code == CatalogErrorCode.staleRecord
              ? l10n.categoryChangedElsewhere
              : l10n.invalidProductCategory,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = l10n.catalogSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        widget.existing == null ? l10n.addCategory : l10n.editCategory,
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 120,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_saving) _save();
              },
              decoration: InputDecoration(
                labelText: l10n.categoryName,
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.saveCategory),
        ),
      ],
    );
  }
}
