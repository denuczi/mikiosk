import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/documents/pdf_export_button.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/inventory_history.dart';
import 'inventory_format.dart';
import 'inventory_list_layout.dart';
import 'inventory_movement_row.dart';

final class InventoryHistoryViewState {
  String _search = '';
  InventoryMovementKind? _kind;
  DateTimeRange? _dates;
}

final class InventoryHistoryView extends ConsumerStatefulWidget {
  const InventoryHistoryView({
    this.productId,
    this.productName,
    this.onClearProduct,
    this.viewState,
    super.key,
  });
  final String? productId;
  final String? productName;
  final VoidCallback? onClearProduct;
  final InventoryHistoryViewState? viewState;

  @override
  ConsumerState<InventoryHistoryView> createState() =>
      _InventoryHistoryViewState();
}

final class _InventoryHistoryViewState
    extends ConsumerState<InventoryHistoryView> {
  static const _pageSize = 50;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _cursors = <int?>[null];
  Timer? _debounce;
  late String _term = widget.viewState?._search.trim() ?? '';
  late InventoryMovementKind? _kind = widget.viewState?._kind;
  late DateTimeRange? _dates = widget.viewState?._dates;

  @override
  void initState() {
    super.initState();
    _search.text = widget.viewState?._search ?? '';
  }

  late Future<List<InventoryMovement>> _page = _load();

  Future<List<InventoryMovement>> _load() => ref
      .read(inventoryHistoryRepositoryProvider)
      .history(
        productId: widget.productId,
        search: _term,
        kind: _kind,
        fromUtcMs: _dates?.start.toUtc().millisecondsSinceEpoch,
        untilUtcMs: _dates == null
            ? null
            : DateTime(
                _dates!.end.year,
                _dates!.end.month,
                _dates!.end.day + 1,
              ).toUtc().millisecondsSinceEpoch,
        beforeId: _cursors.last,
        limit: _pageSize + 1,
      );

  void _refresh() {
    _debounce?.cancel();
    setState(() {
      _term = _search.text.trim();
      _cursors
        ..clear()
        ..add(null);
      _page = _load();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _pageBy(int? cursor, {required bool forward}) {
    if (_search.text.trim() != _term) {
      _refresh();
      return;
    }
    setState(() {
      if (forward) {
        _cursors.add(cursor);
      } else {
        _cursors.removeLast();
      }
      _page = _load();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1970),
      lastDate: today,
      initialDateRange: _dates != null && !_dates!.end.isAfter(today)
          ? _dates
          : null,
    );
    if (!mounted || dates == null) return;
    _dates = dates;
    _refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final state = widget.viewState;
    if (state != null) {
      state._search = _search.text;
      state._kind = _kind;
      state._dates = _dates;
    }
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final date = DateFormat.yMd(Localizations.localeOf(context).toString());
    final kinds = <String, String>{
      '': l10n.inventoryAllTypes,
      for (final kind in InventoryMovementKind.values)
        kind.name: inventoryKindLabel(l10n, kind),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = InventoryListLayout.wide(
          context,
          constraints.maxWidth,
          960,
        );
        return FutureBuilder<List<InventoryMovement>>(
          future: _page,
          builder: (context, snapshot) {
            final rows = snapshot.connectionState == ConnectionState.done
                ? snapshot.data
                : null;
            final visible =
                rows?.take(_pageSize).toList(growable: false) ??
                const <InventoryMovement>[];
            return CustomScrollView(
              key: widget.productId == null
                  ? const PageStorageKey<String>('inventory-history-scroll')
                  : null,
              controller: _scroll,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.productName != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: widget.onClearProduct,
                            icon: const Icon(Icons.clear),
                            label: Text(widget.productName!),
                          ),
                        ),
                      InventoryToolbar(
                        search: InventorySearchField(
                          fieldKey: const Key('inventory-history-search'),
                          controller: _search,
                          hint: l10n.inventorySearchHistory,
                          onChanged: (_) {
                            _debounce?.cancel();
                            _debounce = Timer(
                              const Duration(milliseconds: 250),
                              _refresh,
                            );
                          },
                          onSubmit: _refresh,
                        ),
                        actions: [
                          PdfExportButton(
                            compact: true,
                            allLabel: l10n.xlsxAllMovements,
                            load: (sources, all, _) => sources.inventoryHistory(
                              ref.read(inventoryHistoryRepositoryProvider),
                              all,
                              productId: widget.productId,
                              productName: widget.productName,
                              search: _search.text.trim(),
                              kind: _kind,
                              fromUtcMs: _dates?.start
                                  .toUtc()
                                  .millisecondsSinceEpoch,
                              untilUtcMs: _dates == null
                                  ? null
                                  : DateTime(
                                      _dates!.end.year,
                                      _dates!.end.month,
                                      _dates!.end.day + 1,
                                    ).toUtc().millisecondsSinceEpoch,
                            ),
                          ),
                          InventoryFilterButton<String>(
                            key: const Key('inventory-kind-filter'),
                            label: kinds[_kind?.name ?? '']!,
                            tooltip: l10n.inventoryMovementType,
                            value: _kind?.name ?? '',
                            options: kinds,
                            onSelected: (value) {
                              _kind = value.isEmpty
                                  ? null
                                  : InventoryMovementKind.values.byName(value);
                              _refresh();
                            },
                          ),
                          OutlinedButton.icon(
                            key: const Key('inventory-date-filter'),
                            onPressed: _pickDates,
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _dates == null
                                  ? l10n.salesAllDates
                                  : '${date.format(_dates!.start)} – ${date.format(_dates!.end)}',
                            ),
                          ),
                          if (_kind != null ||
                              _dates != null ||
                              _term.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                _kind = null;
                                _dates = null;
                                _search.clear();
                                _refresh();
                              },
                              child: Text(l10n.clearFilters),
                            ),
                          IconButton(
                            tooltip: l10n.inventoryRefresh,
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                if (snapshot.connectionState != ConnectionState.done)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (rows == null)
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        Text(l10n.inventoryLoadFailed),
                        TextButton(
                          onPressed: _refresh,
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  )
                else if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.inventoryEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else ...[
                  if (wide)
                    SliverToBoxAdapter(
                      child: InventoryListHeader(
                        key: const Key('inventory-history-header'),
                        flex: InventoryListLayout.historyColumns,
                        labels: [
                          l10n.inventoryProductMovement,
                          l10n.inventoryPrevious,
                          l10n.inventoryVariation,
                          l10n.inventoryResult,
                          l10n.inventoryDateTime,
                          '',
                        ],
                        numericColumns: const {1, 2, 3},
                      ),
                    ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => InventoryMovementRow(
                        key: ValueKey(visible[index].id),
                        entry: visible[index],
                        compact: !wide,
                      ),
                      childCount: visible.length,
                    ),
                  ),
                ],
                if (rows != null &&
                    (_cursors.length > 1 || rows.length > _pageSize))
                  SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: l10n.catalogPreviousPage,
                          onPressed: _cursors.length == 1
                              ? null
                              : () => _pageBy(null, forward: false),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text('${_cursors.length}'),
                        IconButton(
                          tooltip: l10n.catalogNextPage,
                          onPressed: rows.length <= _pageSize
                              ? null
                              : () => _pageBy(visible.last.id, forward: true),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
