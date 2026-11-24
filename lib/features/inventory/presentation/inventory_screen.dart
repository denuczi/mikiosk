import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../domain/inventory_stock.dart';
import 'inventory_list_layout.dart';
import 'inventory_stock_row.dart';
import 'inventory_history_view.dart';
import 'stock_change_dialog.dart';

final class InventoryScreen extends StatefulWidget {
  const InventoryScreen({required this.deviceId, super.key});
  final String deviceId;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

final class _InventoryScreenState extends State<InventoryScreen> {
  bool _history = false;
  CatalogItem? _product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = Text(
      l10n.inventoryTitle,
      style: Theme.of(context).textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    );
    final tabs = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        ChoiceChip(
          key: const Key('inventory-stock-tab'),
          label: Text(l10n.inventoryCurrentStock),
          selected: !_history,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _history = false;
                _product = null;
              });
            }
          },
        ),
        ChoiceChip(
          key: const Key('inventory-history-tab'),
          label: Text(l10n.inventoryHistory),
          selected: _history,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _history = true;
                _product = null;
              });
            }
          },
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) =>
                InventoryListLayout.wide(context, constraints.maxWidth, 760)
                ? Row(
                    children: [
                      Expanded(child: title),
                      Flexible(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: tabs,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const SizedBox(height: 8), tabs],
                  ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _history
                ? InventoryHistoryView(
                    key: ValueKey(_product?.id),
                    productId: _product?.id,
                    productName: _product?.name,
                    onClearProduct: () => setState(() => _product = null),
                  )
                : _StockView(
                    deviceId: widget.deviceId,
                    onHistory: (item) => setState(() {
                      _product = item;
                      _history = true;
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}

final class _StockView extends ConsumerStatefulWidget {
  const _StockView({required this.deviceId, required this.onHistory});
  final String deviceId;
  final ValueChanged<CatalogItem> onHistory;

  @override
  ConsumerState<_StockView> createState() => _StockViewState();
}

final class _StockViewState extends ConsumerState<_StockView> {
  static const _pageSize = 50;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  String _term = '';
  int _offset = 0;
  CatalogPageScope _scope = CatalogPageScope.live;

  void _setScope(CatalogPageScope scope) {
    _debounce?.cancel();
    setState(() {
      _scope = scope;
      _term = _search.text.trim();
      _offset = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _applySearch() {
    _debounce?.cancel();
    setState(() {
      _term = _search.text.trim();
      _offset = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _movePage(int delta) {
    if (_search.text.trim() != _term) {
      _applySearch();
      return;
    }
    setState(() => _offset += delta);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _change(
    CatalogItem item,
    InventoryStockOperation operation,
  ) async {
    final repository = ref.read(inventoryStockRepositoryProvider);
    final l10n = AppLocalizations.of(context)!;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StockChangeDialog(
        product: item,
        operation: operation,
        onSave: (change) => repository.apply(
          change,
          deviceId: widget.deviceId,
          timestampUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.inventorySaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = CatalogPageQuery(
      scope: _scope,
      search: _term,
      offset: _offset,
      limit: _pageSize,
    );
    final state = ref.watch(catalogPageProvider(query));
    final page = state.asData?.value;
    // An adjustment can remove the last product from a filtered page.
    // Keep the offset valid without mutating state during build.
    if (page != null && _offset > 0 && _offset >= page.total) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _offset != query.offset ||
            _scope != query.scope ||
            _term != query.search) {
          return;
        }
        final latest = ref.read(catalogPageProvider(query)).asData?.value;
        if (latest == null || _offset < latest.total) return;
        setState(
          () => _offset = latest.total == 0
              ? 0
              : ((latest.total - 1) ~/ _pageSize) * _pageSize,
        );
      });
    }
    final scopes = <CatalogPageScope, String>{
      CatalogPageScope.live: l10n.allProducts,
      CatalogPageScope.active: l10n.activeProducts,
      CatalogPageScope.inactive: l10n.inactiveProducts,
      CatalogPageScope.outOfStock: l10n.inventoryActiveOutOfStock,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = InventoryListLayout.wide(
          context,
          constraints.maxWidth,
          900,
        );
        return CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InventoryToolbar(
                    search: InventorySearchField(
                      fieldKey: const Key('inventory-stock-search'),
                      controller: _search,
                      hint: l10n.searchProducts,
                      onChanged: (_) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 250),
                          _applySearch,
                        );
                      },
                      onSubmit: _applySearch,
                    ),
                    actions: [
                      InventoryFilterButton<CatalogPageScope>(
                        key: const Key('inventory-stock-filter'),
                        label: scopes[_scope]!,
                        tooltip: l10n.inventoryStockFilter,
                        value: _scope,
                        options: scopes,
                        onSelected: _setScope,
                      ),
                      if (_scope != CatalogPageScope.live || _term.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            _search.clear();
                            _setScope(CatalogPageScope.live);
                          },
                          child: Text(l10n.clearFilters),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (page != null)
                        Text(
                          l10n.productResultCount(page.total),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      Text(
                        l10n.inventoryStockHint,
                        style: InventoryListLayout.muted(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            if (state.isLoading)
              const SliverToBoxAdapter(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (page == null)
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    Text(l10n.catalogLoadFailed),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(catalogPageProvider(query)),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              )
            else if (page.items.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.noSearchResults,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else ...[
              if (wide)
                SliverToBoxAdapter(
                  child: InventoryListHeader(
                    key: const Key('inventory-stock-header'),
                    flex: InventoryListLayout.stockColumns,
                    labels: [
                      l10n.productName,
                      l10n.inventoryPhysical,
                      l10n.inventoryReserved,
                      l10n.inventoryAvailable,
                      l10n.inventoryActions,
                    ],
                    numericColumns: const {1, 2, 3, 4},
                  ),
                ),
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final item = page.items[index];
                  return InventoryStockRow(
                    key: ValueKey(item.id),
                    item: item,
                    compact: !wide,
                    onHistory: () => widget.onHistory(item),
                    onChange: (operation) => _change(item, operation),
                  );
                }, childCount: page.items.length),
              ),
            ],
            if (page != null && (_offset > 0 || page.total > _pageSize))
              SliverToBoxAdapter(
                child: CatalogPager(
                  offset: _offset,
                  limit: _pageSize,
                  total: page.total,
                  onPrevious: () => _movePage(-_pageSize),
                  onNext: () => _movePage(_pageSize),
                ),
              ),
          ],
        );
      },
    );
  }
}
