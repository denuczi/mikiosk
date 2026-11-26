import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/documents/pdf_export_button.dart';
import '../../../app/providers.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../access/domain/access_policy.dart';
import '../data/catalog_import_file.dart';
import '../domain/bulk_catalog.dart';
import '../domain/catalog_models.dart';
import '../domain/stock_quantity.dart';

/// A preview is discarded whenever a filter or input changes. Confirmation
/// never recomputes a different batch behind the operator's back.
final class BulkCatalogDialog extends ConsumerStatefulWidget {
  const BulkCatalogDialog({required this.importing, super.key});

  final bool importing;

  @override
  ConsumerState<BulkCatalogDialog> createState() => _BulkCatalogDialogState();
}

final class _BulkCatalogDialogState extends ConsumerState<BulkCatalogDialog> {
  final _amount = TextEditingController();
  BulkPriceMode _mode = BulkPriceMode.percentage;
  String? _categoryId;
  bool _busy = false;
  String? _error;
  String? _fileName;
  BulkPricePlan? _prices;
  BulkImportPlan? _import;
  BulkCatalogRepository? _planRepository;

  void _clearPreview() {
    _prices = null;
    _import = null;
    _planRepository = null;
    _fileName = null;
    _error = null;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _chooseCategory(List<ProductCategory> categories) async {
    final result = await showDialog<CategorySelection>(
      context: context,
      builder: (context) => CategoryPickerDialog(
        categories: categories,
        selectedCategoryId: _categoryId,
        forProduct: widget.importing,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _categoryId = result.categoryId;
        _clearPreview();
      });
    }
  }

  Future<void> _previewPrices(BulkCatalogRepository repository) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final display = MoneyDisplay.of(context);
    setState(() {
      _clearPreview();
      _busy = true;
    });
    try {
      final raw = _amount.text.trim();
      final negative = raw.startsWith('-');
      final unsigned = raw.startsWith('+') || negative ? raw.substring(1) : raw;
      final int amount;
      if (_mode == BulkPriceMode.percentage) {
        amount = parsePercentageBasisPoints(unsigned);
      } else {
        amount = Money.fromDecimal(
          display.canonicalPrice(unsigned, repository.currency),
          repository.currency,
        ).minorUnits;
      }
      final rule = BulkPriceRule(_mode, negative ? -amount : amount);
      final plan = await repository.previewPrices(_categoryId, rule);
      if (mounted) {
        setState(() {
          _prices = plan;
          _planRepository = repository;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = l10n.bulkPriceInvalid);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseFile(BulkCatalogRepository repository) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'CSV / XLSX', extensions: ['csv', 'xlsx']),
        ],
      );
      if (file == null || !mounted) return;
      setState(_clearPreview);
      if (await file.length() > catalogImportByteLimit) {
        throw const FormatException('File too large');
      }
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in file.openRead()) {
        if (chunk.length > catalogImportByteLimit - buffer.length) {
          throw const FormatException('File too large');
        }
        buffer.add(chunk);
      }
      if (!mounted) return;
      final rows = await compute(parseCatalogImport, (
        buffer.takeBytes(),
        file.name.split('.').last.toLowerCase(),
      ));
      if (!mounted) return;
      final assigned = rows
          .map((row) {
            final input = row.input;
            return ImportProductRow(
              row.number,
              ProductInput(
                name: input.name,
                price: input.price,
                barcode: input.barcode,
                cost: input.cost,
                stock: input.stock,
                unit: input.unit,
                categoryId: _categoryId,
              ),
            );
          })
          .toList(growable: false);
      final plan = await repository.previewImport(assigned);
      if (mounted) {
        setState(() {
          _fileName = file.name;
          _import = plan;
          _planRepository = repository;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _clearPreview();
          _error = l10n.bulkFileInvalid;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveTemplate() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final bytes = buildCatalogImportTemplate();
      if (mounted) {
        await savePdfDocument(
          context,
          bytes,
          xlsx: true,
          access: ref.read(commercialAccessProvider),
          action: AccessAction.manageCatalog,
          filenamePrefix: 'mikiosk-products-template',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = l10n.bulkFileInvalid);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _apply() async {
    final repository = _planRepository;
    final prices = _prices;
    final imported = _import;
    if (_busy ||
        repository == null ||
        (widget.importing
            ? imported?.canApply != true
            : prices?.lines.isNotEmpty != true)) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final count = widget.importing
          ? await repository.applyImport(imported!)
          : await repository.applyPrices(prices!);
      if (mounted) Navigator.of(context).pop(count);
    } catch (_) {
      if (mounted) {
        setState(() {
          _clearPreview();
          _error = l10n.bulkApplyFailed;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repositoryState = ref.watch(bulkCatalogRepositoryProvider);
    final repository = repositoryState.value;
    final categoriesState = ref.watch(catalogCategoriesProvider);
    final categories = categoriesState.value ?? const <ProductCategory>[];
    final theme = Theme.of(context);
    final count = widget.importing
        ? _import?.lines.length
        : _prices?.lines.length;
    final ready =
        !_busy && !repositoryState.isLoading && !repositoryState.hasError;
    final canApply =
        ready &&
        repository != null &&
        identical(repository, _planRepository) &&
        (widget.importing
            ? _import?.canApply == true
            : (_prices?.lines.isNotEmpty ?? false));
    final categoryName = categories
        .where((category) => category.id == _categoryId)
        .firstOrNull
        ?.name;
    final selectedCategory = _categoryId != null;
    return CommerceEditorDialog(
      title: widget.importing ? l10n.bulkImportTitle : l10n.bulkPriceTitle,
      maxWidth: 760,
      busy: _busy,
      error: _error ?? (repositoryState.hasError ? l10n.bulkApplyFailed : null),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: canApply ? _apply : null,
          child: Text(l10n.bulkConfirm),
        ),
      ],
      children: [
        Text(widget.importing ? l10n.bulkImportHint : l10n.bulkPriceHint),
        const SizedBox(height: 16),
        Text(
          widget.importing ? l10n.bulkImportCategory : l10n.bulkPriceScope,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed:
                ready && !categoriesState.isLoading && !categoriesState.hasError
                ? () => _chooseCategory(categories)
                : null,
            icon: const Icon(Icons.category_outlined),
            label: Text(
              categoryName ??
                  (selectedCategory
                      ? l10n.bulkCategoryUnavailable
                      : widget.importing
                      ? l10n.noCategory
                      : l10n.bulkAllProducts),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (repository != null)
          Text('${l10n.bulkCurrency}: ${repository.currency.code}'),
        if (widget.importing) ...[
          const SizedBox(height: 10),
          Text(l10n.bulkFileHint),
          const SizedBox(height: 8),
          SelectableText(catalogImportHeaders.join(',')),
          const SizedBox(height: 8),
          Text(l10n.bulkFileExample),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed:
                    ready &&
                        repository != null &&
                        (!selectedCategory || categoryName != null)
                    ? () => _chooseFile(repository)
                    : null,
                icon: const Icon(Icons.file_open_outlined),
                label: Text(l10n.bulkChooseFile),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _saveTemplate,
                icon: const Icon(Icons.download_outlined),
                label: Text(l10n.bulkTemplate),
              ),
            ],
          ),
          if (_fileName != null)
            Text(_fileName!, maxLines: 1, overflow: TextOverflow.ellipsis),
        ] else ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.bulkPercentage),
                selected: _mode == BulkPriceMode.percentage,
                onSelected: ready
                    ? (_) => setState(() {
                        _mode = BulkPriceMode.percentage;
                        _clearPreview();
                      })
                    : null,
              ),
              ChoiceChip(
                label: Text(l10n.bulkFixed),
                selected: _mode == BulkPriceMode.fixed,
                onSelected: ready
                    ? (_) => setState(() {
                        _mode = BulkPriceMode.fixed;
                        _clearPreview();
                      })
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _amount,
            enabled: ready,
            maxLength: 24,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: l10n.bulkChange,
              hintText: '10 / -5',
              suffixText: _mode == BulkPriceMode.percentage
                  ? '%'
                  : repository?.currency.code,
            ),
            onChanged: (_) => setState(_clearPreview),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('bulk-price-preview'),
              onPressed:
                  ready &&
                      repository != null &&
                      (!selectedCategory || categoryName != null)
                  ? () => _previewPrices(repository)
                  : null,
              icon: const Icon(Icons.visibility_outlined),
              label: Text(l10n.bulkPreview),
            ),
          ),
        ],
        if (_busy || repositoryState.isLoading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (count != null) ...[
          const SizedBox(height: 20),
          const Divider(),
          Text(
            '${l10n.bulkPreview} · $count',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          if (count == 0) Text(l10n.bulkNoChanges),
          if (_import != null && !_import!.canApply)
            Text(
              l10n.bulkFixRows,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (count > 0)
            SizedBox(
              height: 260,
              child: ListView.builder(
                primary: false,
                itemCount: count,
                itemBuilder: (context, index) => widget.importing
                    ? _importRow(context, _import!.lines[index])
                    : _priceRow(context, _prices!.lines[index]),
              ),
            ),
        ],
      ],
    );
  }

  Widget _priceRow(BuildContext context, BulkPriceLine line) {
    final display = MoneyDisplay.of(context);
    return ListTile(
      title: Text(line.item.name),
      subtitle: Text(
        '${display.format(line.item.price)} → ${display.format(line.price)}',
      ),
    );
  }

  Widget _importRow(BuildContext context, ImportProductLine line) {
    final l10n = AppLocalizations.of(context)!;
    final issue = switch (line.problem) {
      ImportProblem.invalid => l10n.bulkInvalidRow,
      ImportProblem.duplicateName => l10n.bulkDuplicateName,
      ImportProblem.duplicateBarcode => l10n.duplicateBarcode,
      null => null,
    };
    final item = line.item;
    final display = MoneyDisplay.of(context);
    final price = item == null ? '' : display.format(item.price);
    final cost = item?.cost;
    final stock = item == null
        ? ''
        : '${StockQuantity.decimal(item.stockSteps, item.unit)} ${item.unit.symbol}';
    return ListTile(
      isThreeLine: issue == null,
      leading: Icon(
        issue == null ? Icons.check_circle_outline : Icons.error_outline,
        color: issue == null ? null : Theme.of(context).colorScheme.error,
      ),
      title: Text('${line.row.number}. ${line.row.input.name}'),
      subtitle: Text(
        issue ??
            '$price · ${item?.barcode ?? "—"}\n${l10n.bulkStock}: $stock · ${l10n.bulkCost}: ${cost == null ? "—" : display.format(cost)}',
      ),
    );
  }
}
