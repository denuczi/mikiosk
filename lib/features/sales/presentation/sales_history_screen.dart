import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/sale_history_filter.dart';
import '../domain/sales_repository.dart';
import 'widgets/sales_history_filters.dart';
import 'widgets/sale_detail_dialog.dart';

const _pageSize = 50;

/// The cursor, not the complete ledger, is retained between pages.
final class SalesHistoryScreen extends ConsumerStatefulWidget {
  const SalesHistoryScreen({
    required this.storeId,
    this.customerId,
    this.customerName,
    super.key,
  });
  final String storeId;
  final String? customerId;
  final String? customerName;

  @override
  ConsumerState<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

final class _SalesHistoryScreenState extends ConsumerState<SalesHistoryScreen> {
  final _previous = <SaleHistoryCursor?>[];
  SaleHistoryCursor? _before;
  SaleHistoryFilter _filter = const SaleHistoryFilter();
  late Future<List<SaleHistoryEntry>> _page = _load();

  Future<List<SaleHistoryEntry>> _load() => ref
      .read(salesRepositoryProvider)
      .history(
        widget.storeId,
        customerId: widget.customerId,
        filter: _filter,
        before: _before,
        limit: _pageSize + 1,
      );

  void _refresh() => setState(() {
    _previous.clear();
    _before = null;
    _page = _load();
  });

  void _applyFilter(SaleHistoryFilter filter) {
    _filter = filter;
    _refresh();
  }

  void _next(SaleHistoryEntry last) => setState(() {
    _previous.add(_before);
    _before = (finalizedAtUtcMs: last.finalizedAtUtcMs, id: last.id);
    _page = _load();
  });

  void _back() => setState(() {
    _before = _previous.removeLast();
    _page = _load();
  });

  void _open(SaleHistoryEntry entry) {
    final repository = ref.read(salesRepositoryProvider);
    showDialog<void>(
      context: context,
      builder: (context) => SaleDetailDialog(
        repository: repository,
        storeId: widget.storeId,
        saleId: entry.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.customerId == null
                          ? l10n.salesHistoryTitle
                          : l10n.customerPurchases,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.customerName ?? l10n.salesHistorySubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.salesRefresh,
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SalesHistoryFilters(onChanged: _applyFilter),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<SaleHistoryEntry>>(
              future: _page,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snapshot.data;
                if (rows == null) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.salesLoadFailed),
                        TextButton(
                          onPressed: () => setState(() => _page = _load()),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  );
                }
                final visible = rows.take(_pageSize).toList(growable: false);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Text(
                                _filter.isFiltered
                                    ? l10n.salesNoMatches
                                    : l10n.salesHistoryEmpty,
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.separated(
                              key: ValueKey(_before),
                              itemCount: visible.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) => _SaleRow(
                                entry: visible[index],
                                onTap: () => _open(visible[index]),
                              ),
                            ),
                    ),
                    if (_previous.isNotEmpty || rows.length > _pageSize)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: l10n.catalogPreviousPage,
                            onPressed: _previous.isEmpty ? null : _back,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text('${_previous.length + 1}'),
                          IconButton(
                            tooltip: l10n.catalogNextPage,
                            onPressed: rows.length > _pageSize
                                ? () => _next(visible.last)
                                : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.entry, required this.onTap});
  final SaleHistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_jm();
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: InkWell(
        onTap: onTap,
        key: Key('sale-${entry.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date.format(
                        DateTime.fromMillisecondsSinceEpoch(
                          entry.finalizedAtUtcMs,
                          isUtc: true,
                        ).toLocal(),
                      ),
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      entry.customerName ?? l10n.salesNoCustomer,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (entry.credit.minorUnits > 0)
                      Text(
                        l10n.checkoutCredit,
                        style: theme.textTheme.labelMedium,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      money.formatWithCode(entry.total),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (entry.credit.minorUnits > 0)
                      Text(
                        '${l10n.checkoutCreditDue}: ${money.formatWithCode(entry.credit)}',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
