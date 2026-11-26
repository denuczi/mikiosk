import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/history_date_range.dart';
import '../../features/access/data/commercial_activity_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import 'filters/history_filter_toolbar.dart';

Map<String, String> _eventLabels(AppLocalizations l) => {
  'checkout_started': l.auditEventCheckoutStarted,
  'checkout_replaced': l.auditEventCheckoutReplaced,
  'payment_confirmed': l.auditEventPaymentConfirmed,
  'checkout_abandoned': l.auditEventCheckoutAbandoned,
  'sale_completed': l.auditEventSaleCompleted,
  'return_prepared': l.auditEventReturnPrepared,
  'return_confirmed': l.auditEventReturnConfirmed,
  'return_completed': l.auditEventReturnCompleted,
  'return_abandoned': l.auditEventReturnAbandoned,
  'cash_open': l.auditEventCashOpen,
  'cash_close': l.auditEventCashClose,
  'cash_movement': l.auditEventCashMovement,
  'customer_debt': l.auditEventCustomerDebt,
  'customer_repayment': l.auditEventCustomerRepayment,
  'purchase_received': l.auditEventPurchaseReceived,
  'bulk_prices': l.auditEventBulkPrices,
  'bulk_import': l.auditEventBulkImport,
};

final class CommercialActivityScreen extends StatefulWidget {
  const CommercialActivityScreen({required this.repository, super.key});
  final CommercialActivityRepository repository;

  @override
  State<CommercialActivityScreen> createState() =>
      _CommercialActivityScreenState();
}

final class _CommercialActivityScreenState
    extends State<CommercialActivityScreen> {
  static const _size = CommercialActivityRepository.pageSize;
  final _previous = <ActivityCursor?>[];
  ActivityCursor? _before;
  String _search = '';
  String? _kind;
  HistoryDateBounds _bounds = (fromUtcMs: null, untilUtcMs: null);
  late Future<List<CommercialActivity>> _page = _load();

  Future<List<CommercialActivity>> _load() => widget.repository.page(
    search: _search,
    kind: _kind,
    bounds: _bounds,
    before: _before,
  );

  void _reset() {
    _previous.clear();
    _before = null;
    _page = _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final labels = _eventLabels(l);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.auditTitle),
        actions: [
          IconButton(
            onPressed: () => setState(_reset),
            tooltip: l.retry,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.auditDescription, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              HistoryFilterToolbar(
                keyPrefix: 'commercial-activity',
                searchHint: l.auditSearch,
                onChanged: (search, bounds) => setState(() {
                  _search = search;
                  _bounds = bounds;
                  _reset();
                }),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: PopupMenuButton<String>(
                  tooltip: l.auditAllEvents,
                  onSelected: (kind) => setState(() {
                    _kind = kind.isEmpty ? null : kind;
                    _reset();
                  }),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: '', child: Text(l.auditAllEvents)),
                    for (final entry in labels.entries)
                      PopupMenuItem(value: entry.key, child: Text(entry.value)),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(labels[_kind] ?? l.auditAllEvents),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.expand_more),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<List<CommercialActivity>>(
                  future: _page,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final rows = snapshot.data;
                    if (snapshot.hasError || rows == null) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l.auditLoadFailed),
                            TextButton(
                              onPressed: () => setState(() => _page = _load()),
                              child: Text(l.retry),
                            ),
                          ],
                        ),
                      );
                    }
                    final visible = rows.take(_size).toList(growable: false);
                    return Column(
                      children: [
                        Expanded(
                          child: visible.isEmpty
                              ? Center(child: Text(l.auditEmpty))
                              : ListView.separated(
                                  key: ValueKey(_before),
                                  itemCount: visible.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (_, i) => _ActivityRow(
                                    event: visible[i],
                                    label:
                                        labels[visible[i].cursor.kind] ??
                                        visible[i].cursor.kind,
                                  ),
                                ),
                        ),
                        if (_previous.isNotEmpty || rows.length > _size)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                tooltip: l.catalogPreviousPage,
                                onPressed: _previous.isEmpty
                                    ? null
                                    : () => setState(() {
                                        _before = _previous.removeLast();
                                        _page = _load();
                                      }),
                                icon: const Icon(Icons.chevron_left),
                              ),
                              Text('${_previous.length + 1}'),
                              IconButton(
                                tooltip: l.catalogNextPage,
                                onPressed: rows.length <= _size
                                    ? null
                                    : () => setState(() {
                                        _previous.add(_before);
                                        _before = visible.last.cursor;
                                        _page = _load();
                                      }),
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
        ),
      ),
    );
  }
}

final class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.event, required this.label});
  final CommercialActivity event;
  final String label;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(
          DateTime.fromMillisecondsSinceEpoch(
            event.cursor.occurredAt,
            isUtc: true,
          ).toLocal(),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(label, style: theme.textTheme.titleMedium),
              Text(date, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${l.auditOperator}: ${event.operatorName} · ${event.operatorRole == 'owner' ? l.accessOwner : l.accessCashier}',
          ),
          if (event.approverName case final approver?)
            Text('${l.auditApprover}: $approver'),
          const SizedBox(height: 4),
          SelectableText(
            '${l.auditResource}: ${event.cursor.resourceId}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
