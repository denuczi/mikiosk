import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/history_date_range.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Owns only transient input state. The screen owns the applied query and its
/// cursor, so changing a filter always starts a new result set.
final class HistoryFilterViewState {
  String search = '';
  HistoryPeriod? period;
  ({DateTime start, DateTime end})? range;

  HistoryDateBounds bounds(HistoryPeriod fallback) => historyDateBounds(
    period ?? fallback,
    DateTime.now(),
    start: range?.start,
    end: range?.end,
  );
}

final class HistoryFilterToolbar extends StatefulWidget {
  const HistoryFilterToolbar({
    required this.onChanged,
    required this.searchHint,
    required this.keyPrefix,
    this.invalidSearchMessage,
    this.isValidSearch,
    this.initialPeriod = HistoryPeriod.all,
    this.onReset,
    this.showSearch = true,
    this.additionalActions = const [],
    this.resetPeriod = HistoryPeriod.all,
    this.viewState,
    super.key,
  });

  final void Function(String search, HistoryDateBounds bounds) onChanged;
  final String searchHint;
  final String keyPrefix;
  final String? invalidSearchMessage;
  final bool Function(String)? isValidSearch;
  final HistoryPeriod initialPeriod;
  final VoidCallback? onReset;
  final bool showSearch;
  final List<Widget> additionalActions;
  final HistoryPeriod resetPeriod;
  final HistoryFilterViewState? viewState;

  @override
  State<HistoryFilterToolbar> createState() => HistoryFilterToolbarState();
}

final class HistoryFilterToolbarState extends State<HistoryFilterToolbar>
    with AutomaticKeepAliveClientMixin<HistoryFilterToolbar> {
  final _search = TextEditingController();
  Timer? _debounce;
  late HistoryPeriod _period = widget.initialPeriod;
  ({DateTime start, DateTime end})? _range;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final state = widget.viewState;
    if (state != null) {
      _search.text = state.search;
      _period = state.period ?? widget.initialPeriod;
      _range = state.range;
    }
  }

  void _remember() {
    final state = widget.viewState;
    if (state == null) return;
    state.search = _search.text;
    state.period = _period;
    state.range = _range;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _emit() {
    _debounce?.cancel();
    _remember();
    final bounds = historyDateBounds(
      _period,
      DateTime.now(),
      start: _range?.start,
      end: _range?.end,
    );
    widget.onChanged(_search.text, bounds);
  }

  void applyPendingFilter() {
    if (_debounce?.isActive ?? false) {
      _emit();
    }
  }

  void _searchChanged(String _) {
    _remember();
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _emit);
  }

  Future<void> _selectPeriod(HistoryPeriod? value) async {
    if (value == null) {
      return;
    }
    if (value == HistoryPeriod.custom) {
      final today = DateUtils.dateOnly(DateTime.now());
      final previous = _range;
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1970),
        lastDate: today,
        initialDateRange:
            previous != null &&
                !previous.start.isBefore(DateTime(1970)) &&
                !previous.end.isAfter(today)
            ? DateTimeRange(start: previous.start, end: previous.end)
            : null,
      );
      if (!mounted || range == null) {
        return;
      }
      setState(() {
        _range = (start: range.start, end: range.end);
        _period = value;
      });
    } else {
      setState(() => _period = value);
    }
    _emit();
  }

  /// A chart selection uses the same local-day boundaries as the picker.
  void selectRange(DateTime start, DateTime end) {
    setState(() {
      _range = (start: start, end: end);
      _period = HistoryPeriod.custom;
    });
    _emit();
  }

  void _reset() {
    setState(() {
      _search.clear();
      _period = widget.resetPeriod;
      _range = null;
    });
    widget.onReset?.call();
    _emit();
  }

  String _label(AppLocalizations l10n, HistoryPeriod period) =>
      switch (period) {
        HistoryPeriod.all => l10n.salesAllDates,
        HistoryPeriod.today => l10n.salesToday,
        HistoryPeriod.thisWeek => l10n.salesThisWeek,
        HistoryPeriod.lastWeek => l10n.salesLastWeek,
        HistoryPeriod.thisMonth => l10n.salesThisMonth,
        HistoryPeriod.lastMonth => l10n.salesLastMonth,
        HistoryPeriod.custom => l10n.salesCustomDates,
      };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    final date = DateFormat.yMd(Localizations.localeOf(context).toString());
    final invalid = !(widget.isValidSearch?.call(_search.text) ?? true);
    return LayoutBuilder(
      builder: (context, constraints) {
        final search = TextField(
          key: Key('${widget.keyPrefix}-search'),
          controller: _search,
          maxLength: 80,
          autocorrect: false,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: widget.searchHint,
            counterText: '',
            errorText: invalid ? widget.invalidSearchMessage : null,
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
        final dates = PopupMenuButton<HistoryPeriod>(
          key: Key('${widget.keyPrefix}-period'),
          initialValue: _period,
          tooltip: l10n.salesDateFilter,
          onSelected: _selectPeriod,
          itemBuilder: (context) => [
            for (final period in HistoryPeriod.values)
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
          runSpacing: 8,
          children: [
            ...widget.additionalActions,
            Material(
              color: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: dates,
            ),
            if (_period != widget.resetPeriod ||
                _search.text.isNotEmpty ||
                widget.onReset != null)
              TextButton(onPressed: _reset, child: Text(l10n.clearFilters)),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!widget.showSearch)
              actions
            else if (constraints.maxWidth >= 760 &&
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
            if (_period == HistoryPeriod.custom && _range != null)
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
