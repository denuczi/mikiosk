import '../../../app/documents/pdf_export_button.dart';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../app/widgets/search_shortcuts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/catalog_models.dart';
import '../../../app/design/pos_theme.dart';
import 'catalog_archive_dialogs.dart';
import 'bulk_catalog_dialog.dart';
import 'category_management_screen.dart';
import 'product_editor_dialog.dart';
import 'widgets/product_selection_bar.dart';
import 'widgets/product_management_row.dart';
import 'widgets/product_cost_history_dialog.dart';

/// Management-only catalog surface. A saved product becomes available to the
/// point of sale through Drift streams; this screen never touches draft sales.
final class ProductManagementScreen extends ConsumerStatefulWidget {
  const ProductManagementScreen({
    required this.active,
    this.onOpenLabels,
    this.viewState,
    super.key,
  });

  final bool active;
  final VoidCallback? onOpenLabels;
  final ProductManagementViewState? viewState;

  @override
  ConsumerState<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

enum _AvailabilityFilter { all, active, inactive, outOfStock, deleted }

/// Owned by the workspace, not persisted across operator sessions.
final class ProductManagementViewState {
  String _search = '';
  String? _categoryId;
  _AvailabilityFilter _availability = _AvailabilityFilter.all;
  int _offset = 0;
  bool _showCategories = false;
}

final class _ProductManagementScreenState
    extends ConsumerState<ProductManagementScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final state = widget.viewState;
    if (state != null) {
      _search.text = state._search;
      _query = state._search.trim();
      _categoryId = state._categoryId;
      _availability = state._availability;
      _offset = state._offset;
      _showCategories = state._showCategories;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
  }

  void _focusSearch() {
    if (!mounted || !widget.active || _showCategories) return;
    _searchFocus.requestFocus();
    _search.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _search.text.length,
    );
  }

  Timer? _debounce;
  String _query = '';
  String? _categoryId;
  _AvailabilityFilter _availability = _AvailabilityFilter.all;
  bool _showCategories = false;
  static const int _pageSize = 60;
  int _offset = 0;
  final Map<String, CatalogItem> _selected = {};
  int? _allRevision;
  int _allCount = 0;

  void _clearSelection() {
    _selected.clear();
    _allRevision = null;
    _allCount = 0;
  }

  Future<void> _archiveSelection(
    CatalogPageQuery query,
    CatalogPage page,
  ) async {
    if (_busy || _search.text.trim() != _query) return;
    final all = _allRevision != null;
    final items = List<CatalogItem>.of(_selected.values);
    final count = all ? _allCount : items.length;
    if (count == 0) return;
    final snapshot = CatalogPage(
      items: const [],
      total: count,
      revision: _allRevision ?? page.revision,
    );
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.deleteSelectedProducts),
          content: Text(l10n.bulkArchiveConfirm(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('confirm-bulk-archive'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.deleteSelectedProducts),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final commands = await ref.read(catalogCommandsProvider.future);
      if (all) {
        await commands.archiveMatching(query, snapshot);
      } else {
        await commands.archiveProducts(items);
      }
      if (mounted) {
        setState(_clearSelection);
        _notify(l10n.bulkArchived(count));
      }
    } on CatalogException catch (error) {
      if (mounted) {
        setState(_clearSelection);
        _notify(switch (error.code) {
          CatalogErrorCode.staleRecord => l10n.archiveStaleRecord,
          CatalogErrorCode.stockReserved => l10n.stockReserved,
          _ => l10n.archiveActionFailed,
        });
      }
    } catch (_) {
      if (mounted) _notify(l10n.archiveActionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _movePage(int direction) {
    if (_busy) return;
    setState(() {
      _clearSelection();
      _offset += _pageSize * direction;
    });
  }

  void _setAvailability(_AvailabilityFilter value) {
    if (_busy) return;
    setState(() {
      _availability = value;
      _offset = 0;
      _clearSelection();
    });
  }

  @override
  void didUpdateWidget(covariant ProductManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusSearch();
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final state = widget.viewState;
    if (state != null) {
      state._search = _search.text;
      state._categoryId = _categoryId;
      state._availability = _availability;
      state._offset = _search.text.trim() == _query ? _offset : 0;
      state._showCategories = _showCategories;
    }
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(_clearSelection);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 140), () {
      if (mounted) {
        setState(() {
          _query = value.trim();
          _offset = 0;
          _clearSelection();
        });
      }
    });
  }

  Future<void> _edit([CatalogItem? item]) async {
    if (_busy) return;
    await showDialog<bool>(
      context: context,
      builder: (context) => ProductEditorDialog(existing: item),
    );
    if (mounted) {
      setState(_clearSelection);
      _focusSearch();
    }
  }

  Future<void> _openBulk({required bool importing}) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final count = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (context) => BulkCatalogDialog(importing: importing),
    );
    if (!mounted) return;
    if (count != null) {
      setState(() {
        _clearSelection();
        _offset = 0;
      });
      _notify('${l10n.bulkCompleted}: $count');
    }
    _focusSearch();
  }

  bool _busy = false;

  Future<void> _archive(CatalogItem item) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await confirmProductArchive(context, item.name);
    if (!mounted || !confirmed) return;
    setState(() => _busy = true);
    try {
      final commands = await ref.read(catalogCommandsProvider.future);
      await commands.archiveProduct(item);
      if (mounted) {
        setState(_clearSelection);
        _notify(l10n.productDeleted);
      }
    } on CatalogException catch (error) {
      if (mounted) {
        _notify(
          error.code == CatalogErrorCode.staleRecord
              ? l10n.archiveStaleRecord
              : error.code == CatalogErrorCode.stockReserved
              ? l10n.stockReserved
              : l10n.archiveActionFailed,
        );
      }
    } catch (_) {
      if (mounted) {
        _notify(l10n.archiveActionFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _restore(CatalogItem item) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final commands = await ref.read(catalogCommandsProvider.future);
      try {
        await commands.restoreProduct(item);
      } on CatalogException catch (error) {
        if (error.code != CatalogErrorCode.duplicateBarcode) rethrow;
        if (!mounted) return;
        final confirmed = await confirmRestoreWithoutBarcode(context);
        if (!mounted || !confirmed) return;
        await commands.restoreProduct(item, withoutBarcode: true);
      }
      if (mounted) {
        _notify(l10n.productRestored);
      }
    } on CatalogException catch (error) {
      if (mounted) {
        _notify(switch (error.code) {
          CatalogErrorCode.invalidCategory => l10n.restoreRequiresCategory,
          CatalogErrorCode.staleRecord => l10n.archiveStaleRecord,
          _ => l10n.archiveActionFailed,
        });
      }
    } catch (_) {
      if (mounted) {
        _notify(l10n.archiveActionFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _chooseCategory(List<ProductCategory> categories) async {
    if (_busy) return;
    final selected = await showDialog<CategorySelection>(
      context: context,
      builder: (context) => CategoryPickerDialog(
        categories: categories,
        selectedCategoryId: _categoryId,
        forProduct: false,
      ),
    );
    if (mounted && selected != null) {
      setState(() {
        _categoryId = selected.categoryId;
        _offset = 0;
        _clearSelection();
      });
      _focusSearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showCategories) {
      return CategoryManagementScreen(
        onBack: () => setState(() => _showCategories = false),
      );
    }
    final l10n = AppLocalizations.of(context)!;
    final categoriesState = ref.watch(catalogCategoriesProvider);
    final pageQuery = CatalogPageQuery(
      scope: switch (_availability) {
        _AvailabilityFilter.all => CatalogPageScope.live,
        _AvailabilityFilter.active => CatalogPageScope.active,
        _AvailabilityFilter.inactive => CatalogPageScope.inactive,
        _AvailabilityFilter.outOfStock => CatalogPageScope.outOfStock,
        _AvailabilityFilter.deleted => CatalogPageScope.archived,
      },
      search: _query,
      categoryId: _categoryId,
      offset: _offset,
      limit: _pageSize,
    );
    final productsState = ref.watch(catalogPageProvider(pageQuery));
    final categories = categoriesState.value ?? const <ProductCategory>[];
    return CallbackShortcuts(
      bindings: {
        ...searchShortcutBindings(
          Localizations.localeOf(context),
          _focusSearch,
        ),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): _edit,
      },
      child: Focus(
        autofocus: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: EdgeInsets.fromLTRB(
              constraints.maxWidth >= 960 ? 32 : 18,
              25,
              constraints.maxWidth >= 960 ? 32 : 18,
              18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.productsSection,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.7,
                                ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            l10n.productsManagementHint,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.onOpenLabels != null)
                      IconButton(
                        key: const Key('manage-open-labels'),
                        tooltip: l10n.labelsTitle,
                        onPressed: _busy ? null : widget.onOpenLabels,
                        icon: const Icon(Icons.barcode_reader),
                      ),
                    PdfExportButton(
                      compact: true,
                      enabled: !_busy,
                      allLabel: l10n.pdfAllDirectory,
                      load: (sources, all, _) => sources.products(
                        CatalogPageQuery(
                          scope: pageQuery.scope,
                          search: _search.text.trim(),
                          categoryId: pageQuery.categoryId,
                        ),
                        all,
                      ),
                    ),
                    if (constraints.maxWidth >=
                        580 *
                            MediaQuery.textScalerOf(context).scale(14) /
                            14) ...[
                      const SizedBox(width: 16),
                      FilledButton.icon(
                        key: const Key('manage-add-product'),
                        onPressed: _edit,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.addProduct),
                      ),
                    ],
                  ],
                ),
                if (constraints.maxWidth <
                    580 * MediaQuery.textScalerOf(context).scale(14) / 14) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('manage-add-product'),
                    onPressed: _edit,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addProduct),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('manage-bulk-prices'),
                      onPressed: _busy
                          ? null
                          : () => _openBulk(importing: false),
                      icon: const Icon(Icons.price_change_outlined),
                      label: Text(l10n.bulkPriceTitle),
                    ),
                    OutlinedButton.icon(
                      key: const Key('manage-import-products'),
                      onPressed: _busy
                          ? null
                          : () => _openBulk(importing: true),
                      icon: const Icon(Icons.file_upload_outlined),
                      label: Text(l10n.bulkImportTitle),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('manage-search'),
                  controller: _search,
                  enabled: !_busy,
                  focusNode: _searchFocus,
                  onChanged: _onSearchChanged,
                  onSubmitted: (value) {
                    _debounce?.cancel();
                    setState(() {
                      _query = value.trim();
                      _offset = 0;
                      _clearSelection();
                    });
                  },
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: l10n.searchProducts,
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.cancel,
                            onPressed: () {
                              _search.clear();
                              _debounce?.cancel();
                              setState(() {
                                _query = '';
                                _offset = 0;
                                _clearSelection();
                              });
                              _focusSearch();
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _FilterChip(
                          label: l10n.allProducts,
                          selected: _availability == _AvailabilityFilter.all,
                          onTap: () =>
                              _setAvailability(_AvailabilityFilter.all),
                        ),
                        _FilterChip(
                          label: l10n.activeProducts,
                          selected: _availability == _AvailabilityFilter.active,
                          onTap: () =>
                              _setAvailability(_AvailabilityFilter.active),
                        ),
                        _FilterChip(
                          label: l10n.inactiveProducts,
                          selected:
                              _availability == _AvailabilityFilter.inactive,
                          onTap: () =>
                              _setAvailability(_AvailabilityFilter.inactive),
                        ),
                        _FilterChip(
                          label: l10n.outOfStock,
                          selected:
                              _availability == _AvailabilityFilter.outOfStock,
                          onTap: () =>
                              _setAvailability(_AvailabilityFilter.outOfStock),
                        ),
                        _FilterChip(
                          label: l10n.deletedProducts,
                          selected:
                              _availability == _AvailabilityFilter.deleted,
                          onTap: () =>
                              _setAvailability(_AvailabilityFilter.deleted),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: OutlinedButton.icon(
                            key: const Key('manage-category-filter'),
                            onPressed: () => _chooseCategory(categories),
                            icon: const Icon(Icons.filter_list_rounded),
                            label: Text(
                              categories
                                      .where(
                                        (category) =>
                                            category.id == _categoryId,
                                      )
                                      .isEmpty
                                  ? l10n.productAllCategories
                                  : categories
                                        .firstWhere(
                                          (category) =>
                                              category.id == _categoryId,
                                        )
                                        .name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('manage-categories'),
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _clearSelection();
                                  _showCategories = true;
                                }),
                          icon: const Icon(Icons.tune_rounded),
                          label: Text(l10n.categoryManagement),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: productsState.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, stack) => _ManagementNotice(
                      icon: Icons.error_outline_rounded,
                      title: l10n.catalogLoadFailed,
                      action: l10n.retry,
                      onPressed: () =>
                          ref.invalidate(catalogPageProvider(pageQuery)),
                    ),
                    data: (page) {
                      if (page.items.isEmpty && _offset > 0) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && _offset == pageQuery.offset) {
                            setState(() {
                              _clearSelection();
                              _offset = page.total == 0
                                  ? 0
                                  : ((page.total - 1) ~/ _pageSize) * _pageSize;
                            });
                          }
                        });
                      }
                      if (page.total == 0 &&
                          _availability == _AvailabilityFilter.deleted &&
                          _query.isEmpty &&
                          _categoryId == null) {
                        return Center(child: Text(l10n.noDeletedProducts));
                      }
                      if (page.total == 0 &&
                          _availability == _AvailabilityFilter.all &&
                          _query.isEmpty &&
                          _categoryId == null) {
                        return _ManagementNotice(
                          icon: Icons.inventory_2_outlined,
                          title: l10n.catalogEmptyTitle,
                          action: l10n.addProduct,
                          onPressed: _edit,
                        );
                      }
                      if (page.total == 0) {
                        return _ManagementNotice(
                          icon: Icons.search_off_rounded,
                          title: l10n.noSearchResults,
                          action: l10n.clearFilters,
                          onPressed: () {
                            _search.clear();
                            _debounce?.cancel();
                            setState(() {
                              _query = '';
                              _categoryId = null;
                              _availability = _AvailabilityFilter.all;
                              _offset = 0;
                              _clearSelection();
                            });
                          },
                        );
                      }
                      final names = {for (final c in categories) c.id: c.name};
                      return Column(
                        children: [
                          if (_availability != _AvailabilityFilter.deleted)
                            ProductSelectionBar(
                              page: page,
                              selectedCount: _allRevision != null
                                  ? _allCount
                                  : _selected.length,
                              allSelected: _allRevision != null,
                              pageSelected:
                                  page.items.isNotEmpty &&
                                  page.items.every(
                                    (item) => _selected.containsKey(item.id),
                                  ),
                              busy: _busy || _search.text.trim() != _query,
                              onTogglePage: () => setState(() {
                                final selected =
                                    _allRevision != null ||
                                    page.items.every(
                                      (item) => _selected.containsKey(item.id),
                                    );
                                _clearSelection();
                                if (!selected) {
                                  _selected.addEntries(
                                    page.items.map(
                                      (item) => MapEntry(item.id, item),
                                    ),
                                  );
                                }
                              }),
                              onSelectAll: () => setState(() {
                                _selected.clear();
                                _allRevision = page.revision;
                                _allCount = page.total;
                              }),
                              onClear: () => setState(_clearSelection),
                              onDelete: () =>
                                  _archiveSelection(pageQuery, page),
                            )
                          else
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(l10n.productResultCount(page.total)),
                            ),
                          const SizedBox(height: 8),
                          Expanded(
                            key: const PageStorageKey<String>(
                              'products-scroll',
                            ),
                            child: ListView.separated(
                              key: const Key('manage-product-list'),
                              itemCount: page.items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 9),
                              itemBuilder: (context, index) {
                                final item = page.items[index];
                                return ProductManagementRow(
                                  key: Key('manage-product-${item.id}'),
                                  item: item,
                                  category: item.categoryId == null
                                      ? l10n.emptyCategory
                                      : names[item.categoryId] ??
                                            l10n.archivedCategoryReference,
                                  selected:
                                      _allRevision != null ||
                                      _selected.containsKey(item.id),
                                  onSelect: _allRevision != null
                                      ? null
                                      : () => setState(() {
                                          if (_selected.containsKey(item.id)) {
                                            _selected.remove(item.id);
                                          } else {
                                            _selected[item.id] = item;
                                          }
                                        }),
                                  onEdit: () => _edit(item),
                                  onCostHistory: () => showDialog<void>(
                                    context: context,
                                    builder: (context) =>
                                        ProductCostHistoryDialog(
                                          repository: ref.read(
                                            catalogRepositoryProvider,
                                          ),
                                          product: item,
                                        ),
                                  ),
                                  onDelete: () => _archive(item),
                                  onRestore: () => _restore(item),
                                  archived:
                                      _availability ==
                                      _AvailabilityFilter.deleted,
                                  busy: _busy,
                                );
                              },
                            ),
                          ),
                          CatalogPager(
                            offset: _offset,
                            limit: _pageSize,
                            total: page.total,
                            onPrevious: () => _movePage(-1),
                            onNext: () => _movePage(1),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(
      label,
      style: TextStyle(
        color: selected
            ? PosPalette.selectionInk(context)
            : Theme.of(context).colorScheme.onSurface,
      ),
    ),
    selectedColor: PosPalette.selectionColor(context),
    selected: selected,
    onSelected: (_) => onTap(),
    showCheckmark: false,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
  );
}

final class _ManagementNotice extends StatelessWidget {
  const _ManagementNotice({
    required this.icon,
    required this.title,
    required this.action,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 46,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.add_rounded),
          label: Text(action),
        ),
      ],
    ),
  );
}
