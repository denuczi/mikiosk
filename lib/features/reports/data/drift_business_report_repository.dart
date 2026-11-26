import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../sales/domain/sale_history_filter.dart';
import '../../sales/domain/price_calculation.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/business_report.dart';

typedef _Predicate = ({String sql, List<Variable<Object>> args});

/// Read-only snapshot queries. Do not materialize an entire ledger or use REAL
/// for monetary totals. Cost multiplication uses bounded pages and BigInt.
final class DriftBusinessReportRepository implements BusinessReportRepository {
  DriftBusinessReportRepository(
    this._db,
    this._storeId,
    this._current,
    this._clock, {
    required this._access,
  });
  final CommercialAccess _access;
  final AppDatabase _db;
  final String _storeId;
  final Currency _current;
  final Clock _clock;
  static const _pageSize = 256;
  (int, InventoryReport)? _cachedInventory;
  (int, List<ReceivableReport>)? _cachedDebts;

  void _check(ReportRequest? request) {
    request?.check();
    _access.require(AccessAction.readProfitability);
  }

  Future<List<QueryRow>> _rows(String sql, List<Variable<Object>> args) =>
      _db.customSelect(sql, variables: args).get();
  Future<QueryRow> _one(String sql, List<Variable<Object>> args) =>
      _db.customSelect(sql, variables: args).getSingle();
  Money _money(QueryRow row, String field, Currency c) =>
      Money(row.read<int>(field), c);
  Money _bounded(BigInt n, Currency c) {
    if (n < -(BigInt.one << 63) || n > (BigInt.one << 63) - BigInt.one) {
      throw RangeError('Report exceeds monetary range');
    }
    return Money(n.toInt(), c);
  }

  /// Share checkout's exact extension and round once per product/line.
  BigInt _extended(int minor, int steps, String unitCode, Currency currency) {
    if (steps == 0) {
      return BigInt.zero;
    }
    final quantity = ExactQuantity(steps, QuantityUnit.fromCode(unitCode));
    return BigInt.from(
      PricingMath.extendedPrice(Money(minor, currency), quantity).minorUnits,
    );
  }

  _Predicate _scope(
    Currency c,
    HistoryDateBounds bounds, {
    String alias = 's',
    String digits = 'currency_fraction_digits',
    String date = 's.finalized_at',
    String? customerId,
    String prefix = '',
  }) {
    final conditions = [
      '$alias.store_id=?',
      '$alias.currency_code=?',
      '$alias.$digits=?',
    ];
    final args = <Variable<Object>>[
      Variable.withString(_storeId),
      Variable.withString(c.code),
      Variable.withInt(c.fractionDigits),
    ];
    final from = bounds.fromUtcMs;
    final until = bounds.untilUtcMs;
    if (from != null && until != null && from >= until) {
      throw ArgumentError('Invalid report date bounds');
    }
    if (from != null) {
      conditions.add('$date>=?');
      args.add(Variable.withInt(from));
    }
    if (until != null) {
      conditions.add('$date<?');
      args.add(Variable.withInt(until));
    }
    if (customerId != null) {
      conditions.add('s.customer_id=?');
      args.add(Variable.withString(customerId));
    }
    if (prefix.isNotEmpty) {
      conditions.add('s.id LIKE ?');
      args.add(Variable.withString('$prefix%'));
    }
    return (sql: conditions.join(' AND '), args: args);
  }

  static const HistoryDateBounds _all = (fromUtcMs: null, untilUtcMs: null);
  static const _saleJoin =
      'sale_returns r JOIN sale_records s ON s.id=r.sale_id';
  // For a bounded event-date report, drive the join from the return-date
  // index. Cohort history retains the original sale-first planner choice.
  static const _returnDateJoin =
      'sale_returns r CROSS JOIN sale_records s ON s.id=r.sale_id';

  @override
  Future<List<Currency>> currencies({ReportRequest? request}) async {
    _check(request);
    final result = await _rows(
      '''
SELECT currency_code AS code,currency_fraction_digits AS digits FROM sale_records WHERE store_id=?
UNION SELECT currency_code,fraction_digits FROM expense_records WHERE store_id=?
UNION SELECT currency_code,fraction_digits FROM customer_records WHERE store_id=?
UNION SELECT currency_code,fraction_digits FROM cash_sessions WHERE store_id=?
ORDER BY code,digits
''',
      [for (var i = 0; i < 4; i++) Variable.withString(_storeId)],
    );
    _check(request);
    return {
      _current,
      for (final row in result)
        Currency(row.read<String>('code'), row.read<int>('digits')),
    }.toList(growable: false);
  }

  Future<SalesReport> _sales(
    Currency c,
    _Predicate sold,
    _Predicate returned,
    ReportRequest? request, {
    String returnJoin = _saleJoin,
  }) async {
    _check(request);
    final sales = await _one('''
SELECT COUNT(*) AS n,COALESCE(SUM(subtotal_minor),0) AS gross,
 COALESCE(SUM(line_discount_minor+order_discount_minor+promotion_discount_minor),0) AS discounts,
 COALESCE(SUM(total_minor),0) AS billed,
 COALESCE(SUM(included_tax_minor+added_tax_minor),0) AS tax,
 COALESCE(SUM(credit_minor),0) AS credit
 FROM sale_records s WHERE ${sold.sql}
''', sold.args);
    _check(request);
    final returns = await _one(
      '''SELECT COUNT(*) AS n,COALESCE(SUM(r.total_minor),0) AS refunded
 FROM $returnJoin WHERE ${returned.sql}''',
      returned.args,
    );
    _check(request);
    final returnLines = await _one('''
SELECT COALESCE(SUM(l.tax_minor),0) AS tax,
 COALESCE(SUM(l.recovered_cost_minor),0) AS recovered,
 COUNT(CASE WHEN l.recovered_cost_minor IS NULL THEN 1 END) AS missing
 FROM $returnJoin JOIN sale_return_lines l ON l.return_id=r.id WHERE ${returned.sql}
''', returned.args);
    var known = BigInt.zero;
    var missing = returnLines.read<int>('missing');
    // Keyset over the currency/date index and line primary key.
    (int, String, int)? cursor;
    while (true) {
      _check(request);
      final before = cursor;
      final batch = await _rows(
        '''
SELECT s.finalized_at,s.id,l.position,l.unit_cost_minor,l.quantity,l.unit_code
 FROM sale_records s JOIN sale_line_records l ON l.sale_id=s.id
 WHERE ${sold.sql} ${before == null ? '' : 'AND s.finalized_at>=? AND (s.finalized_at,s.id,l.position)>(?,?,?)'}
 ORDER BY s.finalized_at,s.id,l.position LIMIT $_pageSize
''',
        [
          ...sold.args,
          if (before != null) ...[
            Variable.withInt(before.$1),
            Variable.withInt(before.$1),
            Variable.withString(before.$2),
            Variable.withInt(before.$3),
          ],
        ],
      );
      _check(request);
      for (final row in batch) {
        final cost = row.readNullable<int>('unit_cost_minor');
        if (cost == null) {
          missing++;
        } else {
          known += _extended(
            cost,
            row.read<int>('quantity'),
            row.read<String>('unit_code'),
            c,
          );
        }
      }
      if (batch.length < _pageSize) {
        break;
      }
      final last = batch.last;
      cursor = (
        last.read<int>('finalized_at'),
        last.read<String>('id'),
        last.read<int>('position'),
      );
    }
    _check(request);
    final paymentRows = await _rows(
      '''
WITH tenders AS (
 SELECT p.kind,p.applied_minor AS amount FROM sale_records s JOIN sale_payment_records p ON p.sale_id=s.id WHERE ${sold.sql}
 UNION ALL
 SELECT p.kind,-rp.amount_minor FROM $returnJoin JOIN sale_return_payments rp ON rp.return_id=r.id
 JOIN sale_payment_records p ON p.sale_id=rp.sale_id AND p.position=rp.position WHERE ${returned.sql}
)
SELECT kind,SUM(amount) AS net FROM tenders GROUP BY kind
''',
      [...sold.args, ...returned.args],
    );
    _check(request);
    return SalesReport(
      gross: _money(sales, 'gross', c),
      discounts: _money(sales, 'discounts', c),
      invoiced: _money(sales, 'billed', c),
      refunded: _money(returns, 'refunded', c),
      tax: _money(sales, 'tax', c) - _money(returnLines, 'tax', c),
      knownCost: _bounded(
        known - BigInt.from(returnLines.read<int>('recovered')),
        c,
      ),
      missingCosts: missing,
      count: sales.read<int>('n'),
      returnCount: returns.read<int>('n'),
      credit: _money(sales, 'credit', c),
      payments: Map<PaymentKind, Money>.unmodifiable({
        for (final row in paymentRows)
          PaymentKind.values.byName(row.read<String>('kind')): _money(
            row,
            'net',
            c,
          ),
      }),
    );
  }

  Future<ExpenseReport> _expenses(Currency c, HistoryDateBounds bounds) async {
    final p = _scope(
      c,
      bounds,
      alias: 'e',
      digits: 'fraction_digits',
      date: 'e.recorded_at',
    );
    final rows = await _rows('''SELECT nature,COUNT(*) AS n,
 SUM(CASE WHEN reversal_of IS NULL THEN amount_minor ELSE -amount_minor END) AS net
 FROM expense_records e WHERE ${p.sql} GROUP BY nature''', p.args);
    final map = {for (final row in rows) row.read<String>('nature'): row};
    Money amount(String key) => Money(map[key]?.read<int>('net') ?? 0, c);
    return ExpenseReport(
      amount('operating'),
      amount('inventory'),
      amount('investment'),
      amount('other'),
      amount('unclassified'),
      map['unclassified']?.read<int>('n') ?? 0,
    );
  }

  Future<InventoryReport> _inventory(ReportRequest? request) async {
    // Catalog is global to the single configured store. Include physically
    // held stock even if archived, but disclose unsellable inventory.
    var retail = BigInt.zero, cost = BigInt.zero;
    var products = 0, missing = 0, archived = 0, unavailable = 0;
    String? cursor;
    while (true) {
      _check(request);
      final after = cursor;
      final batch = await _rows(
        '''SELECT id,price_minor,cost_minor,stock_steps,reserved_steps,unit_code,
 currency_code,currency_fraction_digits,deleted_at,is_active FROM catalog_products
 ${after == null ? '' : 'WHERE id>?'} ORDER BY id LIMIT $_pageSize''',
        [if (after != null) Variable.withString(after)],
      );
      _check(request);
      for (final row in batch) {
        final stock = row.read<int>('stock_steps');
        final isArchived =
            row.readNullable<int>('deleted_at') != null ||
            row.read<int>('is_active') == 0;
        if (!isArchived) {
          products++;
          if (stock <= row.read<int>('reserved_steps')) {
            unavailable++;
          }
        }
        if (stock == 0) {
          continue;
        }
        if (row.read<String>('currency_code') != _current.code ||
            row.read<int>('currency_fraction_digits') !=
                _current.fractionDigits) {
          throw const FormatException('Inventory currency mismatch');
        }
        if (isArchived) {
          archived++;
        }
        final unit = row.read<String>('unit_code');
        retail += _extended(
          row.read<int>('price_minor'),
          stock,
          unit,
          _current,
        );
        final value = row.readNullable<int>('cost_minor');
        if (value == null) {
          missing++;
        } else {
          cost += _extended(value, stock, unit, _current);
        }
      }
      if (batch.length < _pageSize) {
        break;
      }
      cursor = batch.last.read<String>('id');
    }
    return InventoryReport(
      _bounded(retail, _current),
      _bounded(cost, _current),
      products,
      missing,
      archived,
      unavailable,
    );
  }

  Future<List<ReceivableReport>> _debts() async {
    final rows = await _rows(
      '''SELECT currency_code,fraction_digits,COUNT(*) AS n,
 COUNT(CASE WHEN balance_minor>0 THEN 1 END) AS debtors,
 COALESCE(SUM(CASE WHEN balance_minor>0 THEN balance_minor ELSE 0 END),0) AS balance
 FROM customer_records WHERE store_id=? GROUP BY currency_code,fraction_digits ORDER BY currency_code,fraction_digits''',
      [Variable.withString(_storeId)],
    );
    if (rows.isEmpty) {
      return [ReceivableReport(Money(0, _current), 0, 0)];
    }
    return [
      for (final row in rows)
        ReceivableReport(
          Money(
            row.read<int>('balance'),
            Currency(
              row.read<String>('currency_code'),
              row.read<int>('fraction_digits'),
            ),
          ),
          row.read<int>('n'),
          row.read<int>('debtors'),
        ),
    ];
  }

  Future<CashReport> _cash(
    Currency c,
    HistoryDateBounds bounds,
    _Predicate sold,
    _Predicate returned,
    ReportRequest? request,
    String returnJoin,
  ) async {
    _check(request);
    final sales = await _one(
      '''SELECT COALESCE(SUM(p.applied_minor),0) AS amount
 FROM sale_records s JOIN cash_session_sales l ON l.sale_id=s.id
 JOIN sale_payment_records p ON p.sale_id=s.id WHERE ${sold.sql} AND p.kind='cash' ''',
      sold.args,
    );
    _check(request);
    final refunds = await _one(
      '''SELECT COALESCE(SUM(m.amount_minor),0) AS amount FROM $returnJoin
 JOIN sale_return_cash_links l ON l.return_id=r.id JOIN cash_movements m ON m.id=l.movement_id WHERE ${returned.sql}''',
      returned.args,
    );
    final movements = _scope(
      c,
      bounds,
      alias: 'cs',
      digits: 'fraction_digits',
      date: 'm.recorded_at',
    );
    _check(request);
    final movement = await _one(
      '''SELECT COALESCE(SUM(CASE WHEN m.kind='deposit' THEN m.amount_minor ELSE 0 END),0) AS deposits,
 COALESCE(SUM(CASE WHEN m.kind='withdrawal' THEN m.amount_minor ELSE 0 END),0) AS withdrawals
 FROM cash_sessions cs JOIN cash_movements m ON m.session_id=cs.id WHERE ${movements.sql}''',
      movements.args,
    );
    final closes = _scope(
      c,
      bounds,
      alias: 'cs',
      digits: 'fraction_digits',
      date: 'cs.closed_at',
    );
    _check(request);
    final closed = await _one(
      '''SELECT COUNT(*) AS n,COALESCE(SUM(counted_minor-expected_minor),0) AS difference
 FROM cash_sessions cs WHERE ${closes.sql} AND closed_at IS NOT NULL''',
      closes.args,
    );
    final open = _scope(c, _all, alias: 'cs', digits: 'fraction_digits');
    _check(request);
    final current = await _db.customSelect(
      '''SELECT cs.opening_minor+t.cash_sales+t.deposits-t.withdrawals AS expected
 FROM cash_sessions cs JOIN cash_session_totals t ON t.id=cs.id WHERE ${open.sql} AND cs.closed_at IS NULL''',
      variables: open.args,
    ).getSingleOrNull();
    _check(request);
    return CashReport(
      _money(sales, 'amount', c),
      _money(refunds, 'amount', c),
      _money(movement, 'deposits', c),
      _money(movement, 'withdrawals', c),
      _money(closed, 'difference', c),
      closed.read<int>('n'),
      current == null ? null : _money(current, 'expected', c),
    );
  }

  Future<List<ReportRank>> _rank(
    Currency c,
    _Predicate sold,
    _Predicate returned, {
    required bool categories,
    required String returnJoin,
  }) async {
    final key = categories ? 'l.category_id' : 'l.product_id';
    final name = categories ? 'cc.name' : 'l.name';
    final join = categories
        ? 'LEFT JOIN catalog_categories cc ON cc.id=l.category_id'
        : '';
    final rows = await _rows(
      '''WITH entries AS (
 SELECT $key AS item,$name AS name,l.total_minor-l.tax_minor AS net
 FROM sale_records s JOIN sale_line_records l ON l.sale_id=s.id $join WHERE ${sold.sql}
 UNION ALL
 SELECT $key,$name,-rl.net_minor FROM $returnJoin JOIN sale_return_lines rl ON rl.return_id=r.id
 JOIN sale_line_records l ON l.sale_id=rl.sale_id AND l.position=rl.position $join WHERE ${returned.sql}
 ) SELECT MAX(name) AS name,SUM(net) AS net FROM entries GROUP BY item ORDER BY net DESC,item LIMIT 8''',
      [...sold.args, ...returned.args],
    );
    return [
      for (final row in rows)
        ReportRank(
          row.readNullable<String>('name') ?? '',
          _money(row, 'net', c),
        ),
    ];
  }

  /// UI requests may reuse the two independent aggregates only when their
  /// database revisions still match the transaction snapshot. Exports never
  /// opt in: they always calculate a fresh snapshot, including nested reads.
  @override
  Future<BusinessReport> load(
    Currency currency,
    HistoryDateBounds bounds, {
    ReportRequest? request,
    bool reuseCurrentAssets = false,
  }) async {
    _check(request);
    (int, InventoryReport)? inventoryEntry;
    (int, List<ReceivableReport>)? debtEntry;
    final report = await _db.transaction(() async {
      _check(request);
      final sold = _scope(currency, bounds);
      final returned = _scope(currency, bounds, date: 'r.recorded_at');
      final returnJoin = bounds.fromUtcMs != null || bounds.untilUtcMs != null
          ? _returnDateJoin
          : _saleJoin;
      final sales = await _sales(
        currency,
        sold,
        returned,
        request,
        returnJoin: returnJoin,
      );
      _check(request);
      final expenses = await _expenses(currency, bounds);
      _check(request);
      if (reuseCurrentAssets) {
        final revisions = await _one('''
SELECT (SELECT revision FROM catalog_selection_revision) AS catalog_revision,
 (SELECT revision FROM customer_selection_revision) AS debt_revision
''', []);
        final catalogRevision = revisions.read<int>('catalog_revision');
        final debtRevision = revisions.read<int>('debt_revision');
        final inventory = _cachedInventory;
        final debts = _cachedDebts;
        inventoryEntry = (
          catalogRevision,
          inventory != null && inventory.$1 == catalogRevision
              ? inventory.$2
              : await _inventory(request),
        );
        _check(request);
        debtEntry = (
          debtRevision,
          debts != null && debts.$1 == debtRevision
              ? debts.$2
              : List<ReceivableReport>.unmodifiable(await _debts()),
        );
      }
      final inventory = inventoryEntry?.$2 ?? await _inventory(request);
      _check(request);
      final debts = debtEntry?.$2 ?? await _debts();
      _check(request);
      final cash = await _cash(
        currency,
        bounds,
        sold,
        returned,
        request,
        returnJoin,
      );
      _check(request);
      final products = await _rank(
        currency,
        sold,
        returned,
        categories: false,
        returnJoin: returnJoin,
      );
      _check(request);
      final categories = await _rank(
        currency,
        sold,
        returned,
        categories: true,
        returnJoin: returnJoin,
      );
      _check(request);
      return BusinessReport(
        sales,
        expenses,
        inventory,
        debts,
        cash,
        products,
        categories,
        _clock.nowUtc(),
      );
    });
    _check(request);
    // Publish only successful read snapshots. A failed/cancelled request does
    // not populate the cache. The repository belongs to the access session.
    if (reuseCurrentAssets) {
      _cachedInventory = inventoryEntry;
      _cachedDebts = debtEntry;
    }
    return report;
  }

  @override
  Future<List<SalesReport>> history(
    SaleHistoryFilter filter, {
    String? customerId,
    ReportRequest? request,
  }) => _db.transaction(() async {
    _check(request);
    if (!filter.hasValidPrefix) {
      return <SalesReport>[];
    }
    final bounds = (fromUtcMs: filter.fromUtcMs, untilUtcMs: filter.untilUtcMs);
    final result = <SalesReport>[];
    for (final c in await currencies(request: request)) {
      _check(request);
      final scope = _scope(
        c,
        bounds,
        customerId: customerId,
        prefix: filter.normalizedPrefix,
      );
      final report = await _sales(c, scope, scope, request);
      if (report.count > 0) {
        result.add(report);
      }
    }
    _check(request);
    return result;
  });

  @override
  Future<List<ReportBucket>> trend(
    Currency currency,
    ReportTrend period, {
    ReportRequest? request,
  }) => _db.transaction(() async {
    _check(request);
    final now = _clock.nowUtc().toLocal();
    final annual = period == ReportTrend.allYears;
    final count = switch (period) {
      ReportTrend.threeMonths => 3,
      ReportTrend.sixMonths => 6,
      ReportTrend.year => 12,
      ReportTrend.allYears => 1,
    };
    final dates = <(DateTime, DateTime)>[];
    final expenseScope = _scope(
      currency,
      _all,
      alias: 'e',
      digits: 'fraction_digits',
      date: 'e.recorded_at',
    );
    if (annual) {
      final scope = _scope(currency, _all);
      final row = await _one(
        '''SELECT MIN(date) AS first FROM (
 SELECT MIN(finalized_at) AS date FROM sale_records s WHERE ${scope.sql}
 UNION ALL SELECT MIN(r.recorded_at) FROM $_saleJoin WHERE ${scope.sql}
 UNION ALL SELECT MIN(e.recorded_at) FROM expense_records e WHERE ${expenseScope.sql})''',
        [...scope.args, ...scope.args, ...expenseScope.args],
      );
      _check(request);
      final first = row.readNullable<int>('first');
      if (first == null) {
        return <ReportBucket>[];
      }
      final start = DateTime.fromMillisecondsSinceEpoch(
        first,
        isUtc: true,
      ).toLocal().year;
      if (now.year - start > 200 || start > now.year) {
        throw const FormatException('Invalid report calendar range');
      }
      for (var y = start; y <= now.year; y++) {
        dates.add((DateTime(y), DateTime(y + 1)));
      }
    } else {
      for (var offset = count - 1; offset >= 0; offset--) {
        dates.add((
          DateTime(now.year, now.month - offset),
          DateTime(now.year, now.month - offset + 1),
        ));
      }
    }
    final buckets = <ReportBucket>[];
    // Each SQL batch receives exact local UTC boundaries, including empty
    // months. Correlated subqueries use the existing sale history index.
    final scope = _scope(currency, _all);
    for (var offset = 0; offset < dates.length; offset += 64) {
      _check(request);
      final batch = dates.skip(offset).take(64).toList(growable: false);
      final marks = List<String>.filled(batch.length, '(?,?,?)').join(',');
      final rows = await _rows(
        '''
WITH periods(idx,start_ms,end_ms) AS (VALUES $marks)
SELECT p.idx,
 (SELECT COALESCE(SUM(total_minor-included_tax_minor-added_tax_minor),0)
 FROM sale_records s WHERE ${scope.sql} AND s.finalized_at>=p.start_ms AND s.finalized_at<p.end_ms) AS sold,
 (SELECT COALESCE(SUM(l.net_minor),0) FROM $_returnDateJoin JOIN sale_return_lines l ON l.return_id=r.id
 WHERE ${scope.sql} AND r.recorded_at>=p.start_ms AND r.recorded_at<p.end_ms) AS returned,
 (SELECT COALESCE(SUM(CASE WHEN e.reversal_of IS NULL THEN e.amount_minor ELSE -e.amount_minor END),0)
 FROM expense_records e WHERE ${expenseScope.sql} AND e.recorded_at>=p.start_ms AND e.recorded_at<p.end_ms) AS expenses
 FROM periods p ORDER BY p.idx
''',
        [
          for (var i = 0; i < batch.length; i++) ...[
            Variable.withInt(i),
            Variable.withInt(batch[i].$1.millisecondsSinceEpoch),
            Variable.withInt(batch[i].$2.millisecondsSinceEpoch),
          ],
          ...scope.args,
          ...scope.args,
          ...expenseScope.args,
        ],
      );
      for (final row in rows) {
        final (start, until) = batch[row.read<int>('idx')];
        buckets.add(
          ReportBucket(
            start,
            until,
            _money(row, 'sold', currency) - _money(row, 'returned', currency),
            _money(row, 'expenses', currency),
          ),
        );
      }
    }
    _check(request);
    return buckets;
  });
}
