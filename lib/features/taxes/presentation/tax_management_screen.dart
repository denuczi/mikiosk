import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../sales/domain/price_calculation.dart';
import '../domain/tax_rule.dart';

/// Tax definitions are administrative drafts: no cart, checkout, or receipt
/// reads this screen's state to calculate or collect a tax.
final class TaxManagementScreen extends ConsumerWidget {
  const TaxManagementScreen({super.key});

  Future<void> _edit(BuildContext context, [TaxRule? existing]) =>
      showDialog<void>(
        context: context,
        builder: (context) => TaxEditorDialog(existing: existing),
      );

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
    TaxRule rule,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.taxArchive),
        content: Text(l10n.taxArchiveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.taxArchive),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) {
      return;
    }
    try {
      await (await ref.read(taxCommandsProvider.future)).archive(rule);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.taxArchived)));
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.taxSaveFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final rules = ref.watch(taxRulesProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Text(
                l10n.taxesTitle,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              FilledButton.icon(
                key: const Key('tax-add'),
                onPressed: () => _edit(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.taxNew),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.taxPreviewOnly,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Expanded(
            child: rules.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(child: Text(l10n.taxSaveFailed)),
              data: (items) => items.isEmpty
                  ? Center(child: Text(l10n.taxEmpty))
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final rule = items[index];
                        final label = switch (rule.scope) {
                          TaxScope.order => l10n.taxOrder,
                          TaxScope.category => l10n.taxCategory,
                          TaxScope.product => l10n.taxProduct,
                        };
                        final mode = rule.mode == TaxMode.included
                            ? l10n.taxIncluded
                            : l10n.taxAdded;
                        final rateText = DiscountRate(rule.rateBasisPoints)
                            .toDecimalString()
                            .replaceAll(
                              '.',
                              Localizations.localeOf(context).languageCode ==
                                      'en'
                                  ? '.'
                                  : ',',
                            );
                        return Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.receipt_long_outlined),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rule.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$rateText% · $mode · $label',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        rule.active
                                            ? l10n.taxActive
                                            : l10n.taxInactive,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  key: Key('tax-edit-${rule.id}'),
                                  tooltip: l10n.edit,
                                  onPressed: () => _edit(context, rule),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  key: Key('tax-delete-${rule.id}'),
                                  tooltip: l10n.taxArchive,
                                  onPressed: () => _archive(context, ref, rule),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

final class TaxEditorDialog extends ConsumerStatefulWidget {
  const TaxEditorDialog({super.key, this.existing});
  final TaxRule? existing;

  @override
  ConsumerState<TaxEditorDialog> createState() => _TaxEditorDialogState();
}

final class _TaxEditorDialogState extends ConsumerState<TaxEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _rate;
  late TaxScope _scope;
  late TaxMode _mode;
  String? _targetId;
  String? _targetName;
  late bool _active;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final original = widget.existing;
    _name = TextEditingController(text: original?.name ?? '');
    _rate = TextEditingController(
      text: original == null
          ? ''
          : DiscountRate(original.rateBasisPoints).toDecimalString(),
    );
    _scope = original?.scope ?? TaxScope.order;
    _mode = original?.mode ?? TaxMode.added;
    _targetId = original?.targetId;
    _active = original?.active ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _selectTarget() async {
    if (_scope == TaxScope.category) {
      List<ProductCategory> categories;
      try {
        categories = await ref.read(catalogCategoriesProvider.future);
      } on Object {
        if (mounted) {
          setState(
            () => _error = AppLocalizations.of(context)!.catalogLoadFailed,
          );
        }
        return;
      }
      if (!mounted) {
        return;
      }
      final selection = await showDialog<CategorySelection>(
        context: context,
        builder: (context) => CategoryPickerDialog(
          categories: categories,
          selectedCategoryId: _targetId,
          forProduct: true,
        ),
      );
      if (mounted && selection != null) {
        setState(() {
          _targetId = selection.categoryId;
          _targetName = categories
              .where((category) => category.id == _targetId)
              .map((category) => category.name)
              .firstOrNull;
        });
      }
    } else if (_scope == TaxScope.product) {
      final item = await showDialog<CatalogItem>(
        context: context,
        builder: (context) => const _TaxProductPicker(),
      );
      if (mounted && item != null) {
        setState(() {
          _targetId = item.id;
          _targetName = item.name;
        });
      }
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final input = TaxInput(
        name: _name.text,
        scope: _scope,
        targetId: _targetId,
        mode: _mode,
        rateBasisPoints: DiscountRate.parse(_rate.text).basisPoints,
        active: _active,
      );
      final commands = await ref.read(taxCommandsProvider.future);
      if (widget.existing case final previous?) {
        await commands.update(previous, input);
      } else {
        await commands.create(input);
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Object {
      if (mounted) {
        setState(() => _error = l10n.taxValidationError);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? l10n.taxNew : l10n.taxEdit,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.taxPreviewOnly,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              TextField(
                key: const Key('tax-name'),
                controller: _name,
                decoration: InputDecoration(labelText: l10n.taxName),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('tax-rate'),
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.taxRate,
                  helperText: l10n.taxRateHint,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TaxScope>(
                initialValue: _scope,
                decoration: InputDecoration(labelText: l10n.taxScope),
                items: [
                  DropdownMenuItem(
                    value: TaxScope.order,
                    child: Text(l10n.taxOrder),
                  ),
                  DropdownMenuItem(
                    value: TaxScope.category,
                    child: Text(l10n.taxCategory),
                  ),
                  DropdownMenuItem(
                    value: TaxScope.product,
                    child: Text(l10n.taxProduct),
                  ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() {
                            _scope = value;
                            _targetId = null;
                            _targetName = null;
                          });
                        }
                      },
              ),
              if (_scope != TaxScope.order) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('tax-target'),
                  onPressed: _saving ? null : _selectTarget,
                  icon: const Icon(Icons.search),
                  label: Text(
                    _targetId == null
                        ? l10n.taxChooseTarget
                        : (_targetName ?? l10n.taxTargetSelected),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<TaxMode>(
                initialValue: _mode,
                decoration: InputDecoration(labelText: l10n.taxMode),
                items: [
                  DropdownMenuItem(
                    value: TaxMode.added,
                    child: Text(l10n.taxAdded),
                  ),
                  DropdownMenuItem(
                    value: TaxMode.included,
                    child: Text(l10n.taxIncluded),
                  ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _mode = value);
                        }
                      },
              ),
              SwitchListTile(
                title: Text(l10n.taxActive),
                value: _active,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _active = value),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  FilledButton(
                    key: const Key('tax-save'),
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.taxSave),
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

/// Server-side pagination keeps product picking bounded even for large shops.
final class _TaxProductPicker extends ConsumerStatefulWidget {
  const _TaxProductPicker();

  @override
  ConsumerState<_TaxProductPicker> createState() => _TaxProductPickerState();
}

final class _TaxProductPickerState extends ConsumerState<_TaxProductPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int _offset = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final page = ref.watch(
      catalogPageProvider(
        CatalogPageQuery(
          scope: CatalogPageScope.live,
          search: _query,
          offset: _offset,
          limit: 40,
        ),
      ),
    );
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 490, maxHeight: 570),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                l10n.promoSelectProduct,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  labelText: l10n.promoSearchProducts,
                ),
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 150), () {
                    if (mounted) {
                      setState(() {
                        _query = value.trim();
                        _offset = 0;
                      });
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: page.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(child: Text(l10n.catalogLoadFailed)),
                  data: (result) => result.items.isEmpty
                      ? Center(child: Text(l10n.promoNoMatch))
                      : ListView.builder(
                          itemCount: result.items.length,
                          itemBuilder: (context, index) {
                            final item = result.items[index];
                            return ListTile(
                              title: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => Navigator.of(context).pop(item),
                            );
                          },
                        ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: l10n.catalogPreviousPage,
                    onPressed: _offset == 0
                        ? null
                        : () => setState(() => _offset -= 40),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: l10n.catalogNextPage,
                    onPressed:
                        page.value == null || _offset + 40 >= page.value!.total
                        ? null
                        : () => setState(() => _offset += 40),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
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
