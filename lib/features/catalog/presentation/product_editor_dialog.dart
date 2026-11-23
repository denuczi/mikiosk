import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../core/presentation/money_display.dart';
import '../../../core/domain/quantity.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/catalog_models.dart';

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
  late final TextEditingController _barcode;
  String? _categoryId;
  bool _active = true;
  QuantityUnit _unit = QuantityUnit.each;
  bool _saving = false;
  bool _priceLocalized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _name = TextEditingController(text: item?.name ?? '');
    _price = TextEditingController(text: item?.price.toDecimalString() ?? '');
    _barcode = TextEditingController(text: item?.barcode ?? '');
    _categoryId = item?.categoryId;
    _active = item?.isActive ?? true;
    _unit = item?.unit ?? QuantityUnit.each;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_priceLocalized) {
      _priceLocalized = true;
      if (widget.existing case final existing?) {
        _price.text = MoneyDisplay.of(context).formatNumber(existing.price);
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _barcode.dispose();
    super.dispose();
  }

  String _message(AppLocalizations l10n, CatalogErrorCode code) =>
      switch (code) {
        CatalogErrorCode.invalidName => l10n.invalidProductName,
        CatalogErrorCode.invalidPrice => l10n.invalidProductPrice,
        CatalogErrorCode.invalidBarcode => l10n.invalidProductBarcode,
        CatalogErrorCode.duplicateBarcode => l10n.duplicateBarcode,
        CatalogErrorCode.staleRecord => l10n.productChangedElsewhere,
        CatalogErrorCode.invalidCategory => l10n.invalidProductCategory,
        CatalogErrorCode.categoryHasProducts => l10n.categoryHasProducts,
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

  Future<void> _save() async {
    if (_saving) return;
    final strings = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // Snapshot form values and context-dependent settings before any async gap.
      final moneyDisplay = MoneyDisplay.of(context);
      final currency = ref.read(countryPackProvider).currency;
      final input = ProductInput(
        name: _name.text,
        price: moneyDisplay.canonicalPrice(_price.text, currency),
        categoryId: _categoryId,
        barcode: _barcode.text,
        isActive: _active,
        unit: _unit,
      );
      final commands = await ref.read(catalogCommandsProvider.future);
      if (widget.existing case final existing?) {
        await commands.update(existing, input);
      } else {
        await commands.create(input);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CatalogException catch (error) {
      if (mounted) setState(() => _error = _message(strings, error.code));
    } on FormatException {
      if (mounted) setState(() => _error = strings.invalidProductPrice);
    } catch (_) {
      if (mounted) setState(() => _error = strings.catalogSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories =
        ref.watch(catalogCategoriesProvider).value ?? const <ProductCategory>[];
    final chosenCategory =
        categories.any((category) => category.id == _categoryId)
        ? _categoryId
        : null;
    final title = widget.existing == null ? l10n.addProduct : l10n.editProduct;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.productFormHint,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _name,
                autofocus: true,
                enabled: !_saving,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.productName),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _price,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                ],
                decoration: InputDecoration(
                  labelText: l10n.sellingPrice,
                  suffixText: MoneyDisplay.of(context)
                      .symbol(ref.watch(countryPackProvider).currency),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<QuantityUnit>(
                key: const Key('product-unit-picker'),
                initialValue: _unit,
                decoration: InputDecoration(labelText: l10n.sellingUnit),
                items: [
                  for (final unit in QuantityUnit.values)
                    DropdownMenuItem(
                      value: unit,
                      child: Text(switch (unit) {
                        QuantityUnit.each => l10n.unitEach,
                        QuantityUnit.kilogram => l10n.unitKilogram,
                        QuantityUnit.liter => l10n.unitLiter,
                      }),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _unit = value);
                      },
              ),
              const SizedBox(height: 5),
              Text(switch (_unit) {
                QuantityUnit.each => l10n.pricePerEach,
                QuantityUnit.kilogram => l10n.pricePerKilogram,
                QuantityUnit.liter => l10n.pricePerLiter,
              }, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              TextField(
                controller: _barcode,
                enabled: !_saving,
                maxLength: 64,
                decoration: InputDecoration(
                  labelText: l10n.barcodeOptional,
                  hintText: l10n.barcodeExample,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('product-category-picker'),
                  onPressed: _saving ? null : () => _chooseCategory(categories),
                  icon: const Icon(Icons.folder_outlined),
                  label: Text(
                    categories.where((c) => c.id == chosenCategory).isEmpty
                        ? l10n.noCategory
                        : categories
                              .firstWhere((c) => c.id == chosenCategory)
                              .name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (widget.existing != null) ...[
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: _active,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _active = value),
                  title: Text(l10n.activeProduct),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.saveProduct),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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
