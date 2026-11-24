import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_history_filter.dart';

/// Owns only transient input state. The screen owns the applied query and its
/// cursor, so changing a filter always starts a new result set.
final class SalesHistoryFilters extends StatefulWidget {
  const SalesHistoryFilters({required this.onChanged, super.key});

  final ValueChanged<SaleHistoryFilter> onChanged;

  @override
  State<SalesHistoryFilters> createState() => _SalesHistoryFiltersState();
}

final class _SalesHistoryFiltersState extends State<SalesHistoryFilters> {
  final _search = TextEditingController();
  Timer? _debounce;
  SaleHistoryPeriod _period = SaleHistoryPeriod.all;
  ({DateTime start, DateTime end})? _range;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _emit() {
    _debounce?.cancel();
    final bounds = historyDateBounds(
      _period,
      DateTime.now(),
      start: _range?.start,
      end: _range?.end,
    );
    widget.onChanged(
      SaleHistoryFilter(
        idPrefix: _search.text,
        fromUtcMs: bounds.fromUtcMs,
        untilUtcMs: bounds.untilUtcMs,
      ),
    );
  }

  void _searchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _emit);
  }

  Future<void> _selectPeriod(SaleHistoryPeriod? value) async {
    if (value == null) return;
    if (value == SaleHistoryPeriod.custom) {
      final today = DateUtils.dateOnly(DateTime.now());
      final previous = _range;
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1970),
        lastDate: today,
        initialDateRange: previous != null && !previous.end.isAfter(today)
            ? DateTimeRange(start: previous.start, end: previous.end)
            : null,
      );
      if (!mounted || range == null) return;
      setState(() {
        _range = (start: range.start, end: range.end);
        _period = value;
      });
    } else {
      setState(() => _period = value);
    }
    _emit();
  }

  void _reset() {
    setState(() {
      _search.clear();
      _period = SaleHistoryPeriod.all;
      _range = null;
    });
    _emit();
  }

  String _label(AppLocalizations l10n, SaleHistoryPeriod period) =>
      switch (period) {
        SaleHistoryPeriod.all => l10n.salesAllDates,
        SaleHistoryPeriod.today => l10n.salesToday,
        SaleHistoryPeriod.thisWeek => l10n.salesThisWeek,
        SaleHistoryPeriod.lastWeek => l10n.salesLastWeek,
        SaleHistoryPeriod.thisMonth => l10n.salesThisMonth,
        SaleHistoryPeriod.lastMonth => l10n.salesLastMonth,
        SaleHistoryPeriod.custom => l10n.salesCustomDates,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final date = DateFormat.yMd(Localizations.localeOf(context).toString());
    final invalid = !SaleHistoryFilter(idPrefix: _search.text).hasValidPrefix;
    return LayoutBuilder(
      builder: (context, constraints) {
        final search = TextField(
          key: const Key('sales-history-search'),
          controller: _search,
          maxLength: 80,
          autocorrect: false,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l10n.salesSearchId,
            counterText: '',
            errorText: invalid ? l10n.salesInvalidId : null,
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l10n.clearFilters,
                    onPressed: () {
                      setState(_search.clear);
                      _emit();
                    },
                    icon: const Icon(Icons.clear),
                  ),
          ),
          onChanged: _searchChanged,
          onSubmitted: (_) => _emit(),
        );
        final dates = PopupMenuButton<SaleHistoryPeriod>(
          key: const Key('sales-history-period'),
          initialValue: _period,
          tooltip: l10n.salesDateFilter,
          onSelected: _selectPeriod,
          itemBuilder: (context) => [
            for (final period in SaleHistoryPeriod.values)
              PopupMenuItem(value: period, child: Text(_label(l10n, period))),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today_outlined, size: 18),
                const SizedBox(width: 8),
                Flexible(child: Text(_label(l10n, _period))),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
        );
        final actions = Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Material(
              color: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: dates,
            ),
            if (_period != SaleHistoryPeriod.all || _search.text.isNotEmpty)
              TextButton(onPressed: _reset, child: Text(l10n.clearFilters)),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (constraints.maxWidth >= 760 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18)
              Row(
                children: [
                  Expanded(flex: 3, child: search),
                  const SizedBox(width: 12),
                  Flexible(flex: 2, child: actions),
                ],
              )
            else ...[
              search,
              const SizedBox(height: 8),
              actions,
            ],
            if (_period == SaleHistoryPeriod.custom && _range != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${date.format(_range!.start)} – ${date.format(_range!.end)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        );
      },
    );
  }
}
