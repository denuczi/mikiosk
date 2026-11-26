import '../../../app/documents/pdf_export_button.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/filters/history_filter_toolbar.dart';
import '../../../app/widgets/filters/history_option_filter.dart';
import '../../../app/widgets/payment_kind_label.dart';
import '../../../core/domain/history_date_range.dart';
import '../../../core/domain/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/expense.dart';
import 'expense_categories_dialog.dart';
import 'expense_editor.dart';
import 'expense_labels.dart';
import 'widgets/expense_dashboard.dart';
import 'widgets/expense_history_list.dart';

final class _ExpenseMetadata {
  const _ExpenseMetadata(this.categories, this.currencies);
  final List<ExpenseCategory> categories;
  final List<Currency> currencies;
}

final class ExpensesViewState {
  HistoryFilterViewState filters = HistoryFilterViewState();
  Currency? _baseCurrency, _currency;
  int? _category;
  PaymentKind? _payment;
  ExpenseStatus _status = ExpenseStatus.all;
  ExpenseTrendPeriod _period = ExpenseTrendPeriod.sixMonths;
}

final class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({
    required this.repository,
    required this.currency,
    this.viewState,
    super.key,
  });
  final ExpenseRepository repository;
  final Currency currency;
  final ExpensesViewState? viewState;
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

final class _ExpensesScreenState extends State<ExpensesScreen> {
  GlobalKey<HistoryFilterToolbarState> _toolbar =
      GlobalKey<HistoryFilterToolbarState>();
  late Currency _currency = widget.viewState?._baseCurrency == widget.currency
      ? widget.viewState?._currency ?? widget.currency
      : widget.currency;
  late HistoryDateBounds _bounds =
      widget.viewState?.filters.bounds(HistoryPeriod.thisMonth) ??
      historyDateBounds(HistoryPeriod.thisMonth, DateTime.now());
  late String _search = widget.viewState?.filters.search ?? '';
  late int? _category = widget.viewState?._category;
  late PaymentKind? _payment = widget.viewState?._payment;
  late ExpenseStatus _status = widget.viewState?._status ?? ExpenseStatus.all;
  late ExpenseTrendPeriod _period =
      widget.viewState?._period ?? ExpenseTrendPeriod.sixMonths;
  int? _before;
  final _previous = <int?>[];
  late Future<_ExpenseMetadata> _metadata = _loadMetadata();
  late Future<ExpenseSummary> _summary = _track(
    widget.repository.summary(_filter),
  );
  late Future<List<Expense>> _history = _track(
    widget.repository.history(filter: _filter),
  );
  late Future<List<ExpenseBucket>> _trend = _track(
    widget.repository.trend(_currency, _period),
  );
  bool _dialog = false;
  String? _actionError;
  _ExpenseMetadata? _lastMetadata;

  ExpenseFilter get _filter => ExpenseFilter(
    search: _search,
    categoryId: _category,
    payment: _payment,
    currency: _currency,
    fromUtcMs: _bounds.fromUtcMs,
    untilUtcMs: _bounds.untilUtcMs,
    status: _status,
  );

  // A sliver may not mount its FutureBuilder until it enters the viewport.
  // Observe errors immediately; a later FutureBuilder still receives them.
  Future<T> _track<T>(Future<T> future) {
    future.ignore();
    return future;
  }

  Future<_ExpenseMetadata> _loadMetadata() async {
    final repository = widget.repository;
    final categories = await repository.categories();
    final currencies = await repository.currencies();
    return _ExpenseMetadata(categories, currencies);
  }

  void _resetPage() {
    _before = null;
    _previous.clear();
  }

  // Filter controls never unmount during an asynchronous query. FutureBuilder
  // ignores superseded futures and never presents old rows as current results.
  void _reloadResults() {
    _resetPage();
    final filter = _filter;
    _summary = _track(widget.repository.summary(filter));
    _history = _track(widget.repository.history(filter: filter));
  }

  void _reloadTrend() {
    _trend = _track(widget.repository.trend(_currency, _period));
  }

  void _apply(VoidCallback change) {
    setState(() {
      change();
      _reloadResults();
    });
  }

  @override
  void didUpdateWidget(covariant ExpensesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.currency != widget.currency) {
      _toolbar = GlobalKey<HistoryFilterToolbarState>();
      final state = widget.viewState;
      if (state != null) state.filters = HistoryFilterViewState();
      _currency = widget.currency;
      _search = '';
      _bounds = historyDateBounds(HistoryPeriod.thisMonth, DateTime.now());
      _category = null;
      _payment = null;
      _status = ExpenseStatus.all;
      _metadata = _loadMetadata();
      _reloadResults();
      _reloadTrend();
      _actionError = null;
      _lastMetadata = null;
    }
  }

  @override
  void dispose() {
    final state = widget.viewState;
    if (state != null) {
      state._baseCurrency = widget.currency;
      state._currency = _currency;
      state._category = _category;
      state._payment = _payment;
      state._status = _status;
      state._period = _period;
    }
    super.dispose();
  }

  Future<void> _refresh({bool clearError = true}) async {
    final repository = widget.repository;
    final future = _loadMetadata();
    setState(() {
      _metadata = future;
      if (clearError) {
        _actionError = null;
      }
    });
    try {
      final meta = await future;
      if (!mounted || repository != widget.repository || _metadata != future) {
        return;
      }
      setState(() {
        if (_category != null &&
            !meta.categories.any((c) => c.id == _category)) {
          _category = null;
        }
        if (!meta.currencies.contains(_currency)) {
          _currency = widget.currency;
        }
        _reloadResults();
        _reloadTrend();
      });
    } catch (_) {
      // The metadata FutureBuilder owns the error and retry state.
    }
  }

  Future<void> _runDialog(Future<void> Function() action) async {
    if (_dialog) {
      return;
    }
    final repository = widget.repository;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _dialog = true;
      _actionError = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted && repository == widget.repository) {
        setState(() => _actionError = expenseError(l10n, error));
      }
    } finally {
      if (mounted) {
        setState(() => _dialog = false);
      }
      if (mounted && repository == widget.repository) {
        await _refresh(clearError: false);
      }
    }
  }

  Future<void> _manage(_ExpenseMetadata meta) => _runDialog(() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExpenseCategoriesDialog(
        repository: widget.repository,
        categories: meta.categories,
      ),
    );
  });

  Future<void> _editor({Expense? original}) async {
    final repository = widget.repository;
    final categories = await repository.categories();
    final cash = await repository.cashContext();
    if (!mounted || repository != widget.repository) {
      return;
    }
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExpenseEditor(
        repository: repository,
        currency: widget.currency,
        categories: categories,
        cash: cash,
        original: original,
      ),
    );
  }

  Future<void> _open(Expense expense) => _runDialog(() async {
    final reverse = await showDialog<bool>(
      context: context,
      builder: (_) => ExpenseDetailsDialog(expense: expense),
    );
    if (mounted && reverse == true) {
      await _editor(original: expense);
    }
  });

  void _selectBucket(ExpenseBucket bucket) {
    final end = DateTime(
      bucket.until.year,
      bucket.until.month,
      bucket.until.day - 1,
    );
    // Use precisely the same inclusive/exclusive period as the chart query.
    _toolbar.currentState?.selectRange(bucket.start, end);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: FutureBuilder<_ExpenseMetadata>(
        future: _metadata,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData) {
            _lastMetadata = snapshot.data;
          }
          final meta = _lastMetadata;
          if (meta == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.expenseTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: snapshot.hasError
                        ? OutlinedButton(
                            onPressed: _refresh,
                            child: Text(l10n.expenseLoadFailed),
                          )
                        : const CircularProgressIndicator(),
                  ),
                ),
              ],
            );
          }
          final loading = snapshot.connectionState != ConnectionState.done;
          final unavailable = loading || snapshot.hasError;
          final categories = meta.categories;
          final currencyOptions = <Currency, String>{
            for (final c in meta.currencies) c: c.code,
            _currency: _currency.code,
          };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.expenseTitle,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.expenseSubtitle,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PdfExportButton(
                        compact: true,
                        enabled: !loading && !_dialog,
                        allLabel: l10n.pdfAllCurrency,
                        beforeLoad: () =>
                            _toolbar.currentState?.applyPendingFilter(),
                        load: (sources, all, _) {
                          return sources.expenses(
                            widget.repository,
                            _filter,
                            all,
                          );
                        },
                      ),
                      IconButton(
                        tooltip: l10n.retry,
                        onPressed: loading || _dialog ? null : _refresh,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                      OutlinedButton.icon(
                        key: const Key('expense-categories'),
                        onPressed: unavailable || _dialog
                            ? null
                            : () => _manage(meta),
                        icon: const Icon(Icons.category_outlined),
                        label: Text(l10n.expenseCategories),
                      ),
                      FilledButton.icon(
                        key: const Key('expense-new'),
                        onPressed: unavailable || _dialog
                            ? null
                            : () => _runDialog(_editor),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.expenseNew),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (loading) const LinearProgressIndicator(),
              if (snapshot.hasError)
                TextButton(
                  onPressed: _refresh,
                  child: Text(l10n.expenseLoadFailed),
                ),
              if (_actionError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _actionError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              Expanded(
                child: ListView(
                  key: const PageStorageKey<String>('expenses-scroll'),
                  children: [
                    if (!categories.any((c) => !c.archived)) ...[
                      ExpenseSurface(
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            Text(l10n.expenseFirstCategory),
                            OutlinedButton.icon(
                              onPressed: unavailable || _dialog
                                  ? null
                                  : () => _manage(meta),
                              icon: const Icon(Icons.add),
                              label: Text(l10n.expenseAddCategory),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    HistoryFilterToolbar(
                      key: _toolbar,
                      keyPrefix: 'expense-history',
                      viewState: widget.viewState?.filters,
                      initialPeriod: HistoryPeriod.thisMonth,
                      searchHint: l10n.expenseSearch,
                      onReset: () {
                        _category = null;
                        _payment = null;
                        _status = ExpenseStatus.all;
                      },
                      onChanged: (search, bounds) => _apply(() {
                        _search = search;
                        _bounds = bounds;
                      }),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        HistoryOptionFilter<Currency>(
                          label: l10n.expenseCurrency,
                          value: _currency,
                          options: currencyOptions,
                          onChanged: (currency) {
                            if (currency != _currency) {
                              _apply(() {
                                _currency = currency;
                                _reloadTrend();
                              });
                            }
                          },
                        ),
                        HistoryOptionFilter<int>(
                          label: l10n.expenseCategory,
                          value: _category ?? 0,
                          options: {
                            0: l10n.expenseAll,
                            for (final c in categories) c.id: c.name,
                          },
                          onChanged: (value) => _apply(
                            () => _category = value == 0 ? null : value,
                          ),
                        ),
                        HistoryOptionFilter<String>(
                          label: l10n.expensePayment,
                          value: _payment?.name ?? '',
                          options: {
                            '': l10n.expenseAll,
                            for (final kind in PaymentKind.values)
                              kind.name: paymentKindLabel(l10n, kind),
                          },
                          onChanged: (value) => _apply(
                            () => _payment = value.isEmpty
                                ? null
                                : PaymentKind.values.byName(value),
                          ),
                        ),
                        HistoryOptionFilter<ExpenseStatus>(
                          label: l10n.expenseStatus,
                          value: _status,
                          options: {
                            for (final status in ExpenseStatus.values)
                              status: expenseStatusLabel(l10n, status),
                          },
                          onChanged: (value) => _apply(() => _status = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    FutureBuilder<ExpenseSummary>(
                      future: _summary,
                      builder: (context, summary) {
                        if (summary.connectionState != ConnectionState.done) {
                          return const ExpenseSurface(
                            child: SizedBox(
                              height: 96,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          );
                        }
                        if (summary.hasError) {
                          return ExpenseSurface(
                            child: TextButton(
                              onPressed: () => _apply(() {}),
                              child: Text(
                                expenseReadError(l10n, summary.error!),
                              ),
                            ),
                          );
                        }
                        return ExpenseSummaryPanel(
                          summary: summary.requireData,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final trend = ExpenseTrendPanel(
                          future: _trend,
                          period: _period,
                          currency: _currency,
                          onPeriod: (value) {
                            if (value != _period) {
                              setState(() {
                                _period = value;
                                _reloadTrend();
                              });
                            }
                          },
                          onBucket: _selectBucket,
                          onRetry: () => setState(_reloadTrend),
                        );
                        final breakdown = FutureBuilder<ExpenseSummary>(
                          future: _summary,
                          builder: (context, summary) {
                            if (summary.connectionState !=
                                ConnectionState.done) {
                              return const ExpenseSurface(
                                child: SizedBox(
                                  height: 120,
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              );
                            }
                            if (summary.hasError) {
                              return ExpenseSurface(
                                child: Text(
                                  expenseReadError(l10n, summary.error!),
                                ),
                              );
                            }
                            return ExpenseCategoryDistribution(
                              categories: summary.requireData.categories,
                            );
                          },
                        );
                        if (constraints.maxWidth >= 940 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 18) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 2, child: trend),
                              const SizedBox(width: 16),
                              Expanded(child: breakdown),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            trend,
                            const SizedBox(height: 16),
                            breakdown,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.expenseMovements,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        FutureBuilder<ExpenseSummary>(
                          future: _summary,
                          builder: (context, snapshot) =>
                              snapshot.connectionState ==
                                      ConnectionState.done &&
                                  snapshot.hasData
                              ? Text(
                                  '${l10n.expenseMovementCount}: ${snapshot.requireData.count}',
                                  style: theme.textTheme.bodySmall,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<List<Expense>>(
                      future: _history,
                      builder: (context, history) {
                        if (history.connectionState != ConnectionState.done) {
                          return const ExpenseSurface(
                            child: SizedBox(
                              height: 100,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          );
                        }
                        if (history.hasError) {
                          return ExpenseSurface(
                            child: TextButton(
                              onPressed: () => _apply(() {}),
                              child: Text(l10n.expenseLoadFailed),
                            ),
                          );
                        }
                        final rows = history.requireData;
                        if (rows.isEmpty) {
                          return ExpenseSurface(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 34,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    l10n.expenseNoResults,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    l10n.expenseEmptyHint,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final visible = rows
                            .take(ExpenseRepository.pageSize)
                            .toList(growable: false);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ExpenseHistoryList(
                              expenses: visible,
                              onOpen: _open,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              children: [
                                Text(
                                  '${_previous.length * ExpenseRepository.pageSize + 1}–${_previous.length * ExpenseRepository.pageSize + visible.length}',
                                  style: theme.textTheme.bodySmall,
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed: _previous.isEmpty
                                          ? null
                                          : () => setState(() {
                                              _before = _previous.removeLast();
                                              _history = _track(
                                                widget.repository.history(
                                                  before: _before,
                                                  filter: _filter,
                                                ),
                                              );
                                            }),
                                      child: Text(l10n.cashPrevious),
                                    ),
                                    OutlinedButton(
                                      onPressed:
                                          rows.length <=
                                              ExpenseRepository.pageSize
                                          ? null
                                          : () => setState(() {
                                              _previous.add(_before);
                                              _before = visible.last.sequence;
                                              _history = _track(
                                                widget.repository.history(
                                                  before: _before,
                                                  filter: _filter,
                                                ),
                                              );
                                            }),
                                      child: Text(l10n.cashNext),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
