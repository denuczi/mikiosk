import '../../../app/documents/pdf_export_button.dart';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/charts/financial_bar_chart.dart';
import '../../../app/widgets/filters/history_filter_toolbar.dart';
import '../../../app/widgets/filters/history_option_filter.dart';
import '../../../core/domain/history_date_range.dart';
import '../../../core/domain/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/business_report.dart';
import 'report_sections.dart';

enum _ReportView { overview, sales, assets, cash }

enum _TrendMetric { revenue, expenses }

final class BusinessReportViewState {
  final filters = HistoryFilterViewState();
  _ReportView _view = _ReportView.overview;
  ReportTrend _period = ReportTrend.sixMonths;
  _TrendMetric _metric = _TrendMetric.revenue;
  Currency? _baseCurrency, _currency;
}

final class BusinessReportsScreen extends StatefulWidget {
  const BusinessReportsScreen({
    required this.repository,
    required this.currency,
    required this.onOpenHistory,
    required this.onOpenInventory,
    required this.onOpenCustomers,
    this.viewState,
    super.key,
  });
  final BusinessReportRepository repository;
  final Currency currency;
  final BusinessReportViewState? viewState;
  final VoidCallback onOpenHistory, onOpenInventory, onOpenCustomers;
  @override
  State<BusinessReportsScreen> createState() => _BusinessReportsScreenState();
}

final class _BusinessReportsScreenState extends State<BusinessReportsScreen> {
  final _toolbar = GlobalKey<HistoryFilterToolbarState>();
  final _scroll = ScrollController();
  late Currency _currency = widget.viewState?._baseCurrency == widget.currency
      ? widget.viewState?._currency ?? widget.currency
      : widget.currency;
  late HistoryDateBounds _bounds =
      widget.viewState?.filters.bounds(HistoryPeriod.thisMonth) ??
      historyDateBounds(HistoryPeriod.thisMonth, DateTime.now());
  late ReportTrend _period = widget.viewState?._period ?? ReportTrend.sixMonths;
  late _ReportView _view = widget.viewState?._view ?? _ReportView.overview;
  late _TrendMetric _metric = widget.viewState?._metric ?? _TrendMetric.revenue;
  ReportRequest? _currencyRequest, _reportRequest, _trendRequest;
  (Currency, HistoryDateBounds)? _requestedReportScope;
  late Future<List<Currency>> _currencies = _loadCurrencies();
  late Future<BusinessReport> _report = _load();
  late Future<List<ReportBucket>> _trend = _loadTrend();

  @override
  void didUpdateWidget(covariant BusinessReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.currency != widget.currency) {
      _currency = widget.currency;
      _currencies = _loadCurrencies();
      _report = _load();
      _trend = _loadTrend();
    }
  }

  @override
  void dispose() {
    final state = widget.viewState;
    if (state != null) {
      state._view = _view;
      state._period = _period;
      state._metric = _metric;
      state._baseCurrency = widget.currency;
      state._currency = _currency;
    }
    _currencyRequest?.cancel();
    _reportRequest?.cancel();
    _trendRequest?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<T> _track<T>(Future<T> future) {
    future.ignore();
    return future;
  }

  Future<List<Currency>> _loadCurrencies() {
    _currencyRequest?.cancel();
    final request = _currencyRequest = ReportRequest();
    return _track(widget.repository.currencies(request: request));
  }

  Future<BusinessReport> _load({bool reuseCurrentAssets = true}) {
    _reportRequest?.cancel();
    final request = _reportRequest = ReportRequest();
    _requestedReportScope = (_currency, _bounds);
    return _track(
      widget.repository.load(
        _currency,
        _bounds,
        request: request,
        reuseCurrentAssets: reuseCurrentAssets,
      ),
    );
  }

  Future<List<ReportBucket>> _loadTrend() {
    _trendRequest?.cancel();
    final request = _trendRequest = ReportRequest();
    return _track(
      widget.repository.trend(_currency, _period, request: request),
    );
  }

  void _refresh() => setState(() {
    _currencies = _loadCurrencies();
    _report = _load(reuseCurrentAssets: false);
    _trend = _loadTrend();
  });

  void _selectView(_ReportView view) {
    if (_view == view) {
      return;
    }
    setState(() => _view = view);
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final views = {
      _ReportView.overview: l.reportOverview,
      _ReportView.sales: l.reportSales,
      _ReportView.assets: l.reportAssets,
      _ReportView.cash: l.reportCashAndExpenses,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  l.reportTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              PdfExportButton(
                compact: true,
                load: (sources, _, _) => sources.business(
                  widget.repository,
                  _currency,
                  _bounds,
                  _period,
                ),
              ),
              IconButton(
                tooltip: l.salesRefresh,
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              child: SingleChildScrollView(
                key: const PageStorageKey<String>('reports-scroll'),
                controller: _scroll,
                padding: const EdgeInsets.only(right: 8, bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final entry in views.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: _view == entry.key,
                            onSelected: (_) => _selectView(entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Offstage(
                      offstage: _view == _ReportView.assets,
                      child: HistoryFilterToolbar(
                        key: _toolbar,
                        keyPrefix: 'reports',
                        viewState: widget.viewState?.filters,
                        searchHint: '',
                        showSearch: false,
                        initialPeriod: HistoryPeriod.thisMonth,
                        resetPeriod: HistoryPeriod.thisMonth,
                        additionalActions: [
                          FutureBuilder<List<Currency>>(
                            future: _currencies,
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return TextButton(
                                  onPressed: _refresh,
                                  child: Text(l.retry),
                                );
                              }
                              return HistoryOptionFilter<Currency>(
                                label: l.expenseCurrency,
                                value: _currency,
                                options: {
                                  for (final c in {
                                    _currency,
                                    ...?snapshot.data,
                                  })
                                    c: c.code,
                                },
                                onChanged: (c) {
                                  if (c == _currency) {
                                    return;
                                  }
                                  setState(() {
                                    _currency = c;
                                    _report = _load();
                                    _trend = _loadTrend();
                                  });
                                },
                              );
                            },
                          ),
                        ],
                        onReset: _currency == widget.currency
                            ? null
                            : () => setState(() {
                                _currency = widget.currency;
                                _trend = _loadTrend();
                              }),
                        onChanged: (_, bounds) {
                          if (_requestedReportScope == (_currency, bounds)) {
                            return;
                          }
                          setState(() {
                            _bounds = bounds;
                            _report = _load();
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder<BusinessReport>(
                      future: _report,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final report = snapshot.data;
                        if (report == null) {
                          return ReportPanel(
                            title: l.reportLoadFailed,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.reportLoadHint),
                                TextButton(
                                  onPressed: _refresh,
                                  child: Text(l.retry),
                                ),
                              ],
                            ),
                          );
                        }
                        final asOf = DateFormat.yMMMd(
                          Localizations.localeOf(context).toString(),
                        ).add_jm().format(report.asOf.toLocal());
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_view == _ReportView.overview) ...[
                              ReportOverviewMetrics(report),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final trend = _trendPanel(
                                    l,
                                    _metric,
                                    selectable: true,
                                  );
                                  final current = _currentSummary(
                                    l,
                                    report,
                                    asOf,
                                  );
                                  if (constraints.maxWidth >= 1000 &&
                                      MediaQuery.textScalerOf(context)
                                              .scale(14) <=
                                          18) {
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(flex: 3, child: trend),
                                        const SizedBox(width: 12),
                                        Expanded(flex: 2, child: current),
                                      ],
                                    );
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      current,
                                      const SizedBox(height: 12),
                                      trend,
                                    ],
                                  );
                                },
                              ),
                            ],
                            if (_view == _ReportView.sales) ...[
                              ReportOverviewMetrics(report),
                              const SizedBox(height: 12),
                              ReportColumns(
                                minimum: 440,
                                children: [
                                  _trendPanel(l, _TrendMetric.revenue),
                                  ReportPayments(report.sales),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ReportPanel(
                                title: l.reportSales,
                                subtitle: l.reportPeriodScope,
                                action: TextButton(
                                  onPressed: widget.onOpenHistory,
                                  child: Text(l.salesHistoryTitle),
                                ),
                                child: SalesReportDetails(
                                  report: report.sales,
                                  showHeadline: false,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ReportColumns(
                                minimum: 390,
                                children: [
                                  ReportRanking(
                                    title: l.reportTopProducts,
                                    entries: report.products,
                                  ),
                                  ReportRanking(
                                    title: l.reportTopCategories,
                                    entries: report.categories,
                                  ),
                                ],
                              ),
                            ],
                            if (_view == _ReportView.assets) ...[
                              _snapshotHeading(l, asOf),
                              const SizedBox(height: 8),
                              _assets(report),
                            ],
                            if (_view == _ReportView.cash) ...[
                              ReportColumns(
                                minimum: 390,
                                children: [
                                  ReportExpenses(report.expenses),
                                  ReportCash(report.cash),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _trendPanel(l, _TrendMetric.expenses),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _currentSummary(
    AppLocalizations l,
    BusinessReport report,
    String asOf,
  ) => ReportPanel(
    title: l.reportCurrentSnapshot,
    subtitle: '${l.reportCurrentScope} · $asOf',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportAmount(
          l.reportRetailShort,
          report.inventory.retail,
          prominent: true,
        ),
        const SizedBox(height: 8),
        ReportAmount(
          report.inventory.missingCosts > 0
              ? l.reportPartialCostShort
              : l.reportInventoryCost,
          report.inventory.knownCost,
        ),
        if (report.inventory.missingCosts > 0)
          ReportNotice(
            '${l.reportStockMissingCost}: ${report.inventory.missingCosts}',
          ),
        const Divider(height: 22),
        for (final d in report.debts) ...[
          ReportAmount(l.reportDebtShort, d.balance, prominent: true),
          Text('${l.reportDebtors}: ${d.debtors} / ${d.customers}'),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => _selectView(_ReportView.assets),
            child: Text(l.reportViewAssets),
          ),
        ),
      ],
    ),
  );

  Widget _snapshotHeading(AppLocalizations l, String asOf) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        l.reportCurrentSnapshot,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      Text(asOf, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  Widget _assets(BusinessReport report) => ReportColumns(
    minimum: 390,
    children: [
      ReportInventory(
        report.inventory,
        onOpenInventory: widget.onOpenInventory,
      ),
      ReportDebt(report.debts, onOpenCustomers: widget.onOpenCustomers),
    ],
  );

  Widget _trendPanel(
    AppLocalizations l,
    _TrendMetric metric, {
    bool selectable = false,
  }) => ReportPanel(
    title: metric == _TrendMetric.revenue ? l.reportTrend : l.expenseTrend,
    subtitle: '${_currency.code} · ${l.reportTrendScope}',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectable) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const Key('reports-trend-revenue'),
                label: Text(l.reportRevenueShort),
                selected: metric == _TrendMetric.revenue,
                onSelected: (_) =>
                    setState(() => _metric = _TrendMetric.revenue),
              ),
              ChoiceChip(
                key: const Key('reports-trend-expenses'),
                label: Text(l.expenseNet),
                selected: metric == _TrendMetric.expenses,
                onSelected: (_) =>
                    setState(() => _metric = _TrendMetric.expenses),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry in {
              ReportTrend.threeMonths: l.expenseTrend3,
              ReportTrend.sixMonths: l.expenseTrend6,
              ReportTrend.year: l.expenseTrend12,
              ReportTrend.allYears: l.expenseTrendAll,
            }.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: _period == entry.key,
                onSelected: (_) {
                  if (_period != entry.key) {
                    setState(() {
                      _period = entry.key;
                      _trend = _loadTrend();
                    });
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<ReportBucket>>(
          future: _trend,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 150,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final data = snapshot.data;
            if (data == null) {
              return TextButton(
                onPressed: () => setState(() => _trend = _loadTrend()),
                child: Text(l.retry),
              );
            }
            if (data.isEmpty) {
              return Text(l.reportNoData);
            }
            final locale = Localizations.localeOf(context).toString();
            final format = _period == ReportTrend.allYears
                ? DateFormat.y(locale)
                : DateFormat('MMM yy', locale);
            final points = [
              for (final b in data)
                FinancialBarPoint(
                  format.format(b.start),
                  metric == _TrendMetric.revenue ? b.revenue : b.expenses,
                ),
            ];
            return FinancialBarChart(
              points: points,
              valuesLabel: l.expenseChartValues,
              onSelected: (i) {
                final b = data[i];
                final now = DateTime.now();
                final end = DateTime(
                  b.until.year,
                  b.until.month,
                  b.until.day - 1,
                );
                _toolbar.currentState?.selectRange(
                  b.start,
                  end.isAfter(now)
                      ? DateTime(now.year, now.month, now.day)
                      : end,
                );
                if (_scroll.hasClients) {
                  _scroll.jumpTo(0);
                }
              },
            );
          },
        ),
      ],
    ),
  );
}
