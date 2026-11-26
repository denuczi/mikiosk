import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../../../core/data/app_database.dart';
import '../../../core/data/cash_register_guard.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../../sales/domain/sale_payments.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/expense.dart';

final class DriftExpenseRepository implements ExpenseRepository {
  const DriftExpenseRepository(
    this._db,
    this._store,
    this._currency,
    this._clock,
    this._ids, {
    required this._access,
  });
  final CommercialAccess _access;
  final AppDatabase _db;
  final StoreConfiguration _store;
  final Currency _currency;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  String newId() => _ids.next();

  Future<void> _epoch() async {
    if (await readCurrencyEpoch(_db) != _store.currencyEpoch) {
      throw const ExpenseException(ExpenseFailure.stale);
    }
  }

  String _text(String value, int max) {
    final result = value.trim();
    if (result.isEmpty ||
        result.length > max ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(result)) {
      throw const ExpenseException(ExpenseFailure.invalidInput);
    }
    return result;
  }

  ExpenseCategory _category(QueryRow row) => ExpenseCategory(
    row.read<int>('category_id'),
    row.read<String>('category_name'),
    row.read<int>('archived') != 0,
    usageCount: row.read<int>('usage_count'),
    nature: ExpenseNature.values.byName(row.read<String>('category_nature')),
  );

  @override
  Future<List<ExpenseCategory>> categories() async {
    _access.require(AccessAction.manageExpenses);
    return (await _db
            .customSelect(
              'SELECT c.id AS category_id,c.name AS category_name,c.archived,c.nature AS category_nature,(SELECT COUNT(*) FROM expense_records e WHERE e.category_id=c.id) AS usage_count FROM expense_categories c WHERE c.store_id=? ORDER BY c.archived,c.name_key,c.id LIMIT ${ExpenseRepository.categoryLimit}',
              variables: [Variable.withString(_store.id)],
            )
            .get())
        .map(_category)
        .toList(growable: false);
  }

  @override
  Future<void> createCategory(
    String name, {
    ExpenseNature nature = ExpenseNature.unclassified,
  }) => _db.transaction(() async {
    _access.require(AccessAction.manageExpenses);
    await _epoch();
    final label = _text(name, 80);
    final key = label.toLowerCase();
    final existing = await categories();
    if (existing.any((c) => c.name.toLowerCase() == key)) {
      throw const ExpenseException(ExpenseFailure.duplicateCategory);
    }
    if (existing.length >= ExpenseRepository.categoryLimit) {
      throw const ExpenseException(ExpenseFailure.categoryLimit);
    }
    await _db.customStatement(
      'INSERT INTO expense_categories(store_id,name,name_key,nature) VALUES (?,?,?,?)',
      [_store.id, label, key, nature.name],
    );
  });

  @override
  Future<void> setCategoryArchived(ExpenseCategory category, bool archived) =>
      _db.transaction(() async {
        _access.require(AccessAction.manageExpenses);
        await _epoch();
        final changed = await _db.customUpdate(
          'UPDATE expense_categories SET archived=? WHERE store_id=? AND id=? AND archived=?',
          variables: [
            Variable.withInt(archived ? 1 : 0),
            Variable.withString(_store.id),
            Variable.withInt(category.id),
            Variable.withInt(category.archived ? 1 : 0),
          ],
        );
        if (changed != 1) {
          throw const ExpenseException(ExpenseFailure.stale);
        }
      });

  @override
  Future<void> updateCategory(
    ExpenseCategory category,
    String name,
    ExpenseNature nature,
  ) => _db.transaction(() async {
    _access.require(AccessAction.manageExpenses);
    await _epoch();
    final label = _text(name, 80);
    final all = await categories();
    final matches = all.where((c) => c.id == category.id);
    if (matches.isEmpty ||
        matches.single.name != category.name ||
        matches.single.archived != category.archived ||
        matches.single.nature != category.nature) {
      throw const ExpenseException(ExpenseFailure.stale);
    }
    if (matches.single.usageCount > 0 && label != category.name) {
      throw const ExpenseException(ExpenseFailure.categoryInUse);
    }
    if (all.any(
      (c) => c.id != category.id && c.name.toLowerCase() == label.toLowerCase(),
    )) {
      throw const ExpenseException(ExpenseFailure.duplicateCategory);
    }
    await _db.customStatement(
      'UPDATE expense_categories SET name=?,name_key=?,nature=? WHERE store_id=? AND id=?',
      [label, label.toLowerCase(), nature.name, _store.id, category.id],
    );
  });

  @override
  Future<void> deleteCategory(ExpenseCategory category) =>
      _db.transaction(() async {
        _access.require(AccessAction.manageExpenses);
        await _epoch();
        final matches = (await categories()).where((c) => c.id == category.id);
        if (matches.isEmpty ||
            matches.single.name != category.name ||
            matches.single.archived != category.archived ||
            matches.single.nature != category.nature) {
          throw const ExpenseException(ExpenseFailure.stale);
        }
        if (matches.single.usageCount > 0) {
          throw const ExpenseException(ExpenseFailure.categoryInUse);
        }
        await _db.customStatement(
          'DELETE FROM expense_categories WHERE store_id=? AND id=?',
          [_store.id, category.id],
        );
      });

  static const _select = '''
SELECT e.*,c.name AS category_name,c.archived,c.nature AS category_nature,0 AS usage_count,
 (SELECT o.seq FROM expense_records o WHERE o.id=e.reversal_of) AS original_seq,
 EXISTS(SELECT 1 FROM expense_records r WHERE r.reversal_of=e.id) AS reversed
 FROM expense_records e JOIN expense_categories c ON c.id=e.category_id
''';

  Expense _map(QueryRow row) => Expense(
    sequence: row.read<int>('seq'),
    id: row.read<String>('id'),
    category: _category(row),
    description: row.read<String>('description'),
    reference: row.readNullable<String>('reference'),
    amount: Money(
      row.read<int>('amount_minor'),
      Currency(
        row.read<String>('currency_code'),
        row.read<int>('fraction_digits'),
      ),
    ),
    payment: PaymentKind.values.byName(row.read<String>('payment_kind')),
    recordedAt: row.read<int>('recorded_at'),
    nature: ExpenseNature.values.byName(row.read<String>('nature')),
    reversed: row.read<int>('reversed') != 0,
    reversalOf: row.readNullable<String>('reversal_of'),
    originalSequence: row.readNullable<int>('original_seq'),
    cashSessionId: row.readNullable<int>('cash_session_id'),
  );

  // SQLite lower() is ASCII-only. Fold common Spanish/Portuguese uppercase
  // accents explicitly without depending on a platform ICU extension.
  static String _fold(String column) {
    var expression = 'lower($column)';
    const accented = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÑÇ';
    final lower = accented.toLowerCase();
    for (var i = 0; i < accented.length; i++) {
      expression = "replace($expression,'${accented[i]}','${lower[i]}')";
    }
    return expression;
  }

  ({String sql, List<Variable<Object>> args}) _predicate(ExpenseFilter filter) {
    final clauses = <String>['e.store_id=?'];
    final args = <Variable<Object>>[Variable.withString(_store.id)];
    void add(String sql, Variable<Object> value) {
      clauses.add(sql);
      args.add(value);
    }

    final search = filter.search.trim();
    if (search.length > 80 ||
        (filter.fromUtcMs != null &&
            filter.untilUtcMs != null &&
            filter.fromUtcMs! >= filter.untilUtcMs!)) {
      throw const ExpenseException(ExpenseFailure.invalidInput);
    }
    if (search.isNotEmpty) {
      // Literal substring search: %, _ and backslashes are ordinary input.
      final term = search.startsWith('#') ? search.substring(1) : search;
      final sequence = int.tryParse(term);
      final literal = search.toLowerCase();
      final descriptions = [
        "e.description",
        "COALESCE(e.reference,'')",
        "c.name",
      ];
      final original = ["o.description", "COALESCE(o.reference,'')"];
      final direct = descriptions
          .map((column) => 'instr(${_fold(column)},?)>0')
          .join(' OR ');
      final reversedMatch = original
          .map((column) => 'instr(${_fold(column)},?)>0')
          .join(' OR ');
      clauses.add(
        "($direct OR EXISTS(SELECT 1 FROM expense_records o WHERE o.id=e.reversal_of AND ($reversedMatch))${sequence == null ? '' : ' OR e.seq=?'})",
      );
      args.addAll([
        for (var i = 0; i < descriptions.length + original.length; i++)
          Variable.withString(literal),
        if (sequence != null) Variable.withInt(sequence),
      ]);
    }
    final currency = filter.currency;
    if (currency != null) {
      add('e.currency_code=?', Variable.withString(currency.code));
      add('e.fraction_digits=?', Variable.withInt(currency.fractionDigits));
    }
    if (filter.categoryId != null) {
      add('e.category_id=?', Variable.withInt(filter.categoryId!));
    }
    if (filter.payment != null) {
      add('e.payment_kind=?', Variable.withString(filter.payment!.name));
    }
    if (filter.fromUtcMs != null) {
      add('e.recorded_at>=?', Variable.withInt(filter.fromUtcMs!));
    }
    if (filter.untilUtcMs != null) {
      add('e.recorded_at<?', Variable.withInt(filter.untilUtcMs!));
    }
    const reversed =
        'EXISTS(SELECT 1 FROM expense_records r WHERE r.reversal_of=e.id)';
    switch (filter.status) {
      case ExpenseStatus.all:
        break;
      case ExpenseStatus.active:
        clauses.add('e.reversal_of IS NULL AND NOT $reversed');
      case ExpenseStatus.reversed:
        clauses.add('e.reversal_of IS NULL AND $reversed');
      case ExpenseStatus.reversals:
        clauses.add('e.reversal_of IS NOT NULL');
    }
    return (sql: clauses.join(' AND '), args: args);
  }

  @override
  Future<List<Currency>> currencies() async {
    _access.require(AccessAction.manageExpenses);
    final rows = await _db
        .customSelect(
          'SELECT DISTINCT currency_code,fraction_digits FROM expense_records WHERE store_id=? ORDER BY currency_code,fraction_digits',
          variables: [Variable.withString(_store.id)],
        )
        .get();
    return <Currency>{
      _currency,
      for (final row in rows)
        Currency(
          row.read<String>('currency_code'),
          row.read<int>('fraction_digits'),
        ),
    }.toList(growable: false);
  }

  @override
  Future<List<Expense>> history({
    int? before,
    ExpenseFilter filter = const ExpenseFilter(),
  }) async {
    _access.require(AccessAction.manageExpenses);
    final predicate = _predicate(filter);
    final rows = await _db
        .customSelect(
          '$_select WHERE ${predicate.sql} ${before == null ? '' : 'AND e.seq<?'} ORDER BY e.seq DESC LIMIT ${ExpenseRepository.pageSize + 1}',
          variables: [
            ...predicate.args,
            if (before != null) Variable.withInt(before),
          ],
        )
        .get();
    return rows.map(_map).toList(growable: false);
  }

  static const _signed =
      'CASE WHEN e.reversal_of IS NULL THEN e.amount_minor ELSE -e.amount_minor END';
  static const _source =
      'expense_records e JOIN expense_categories c ON c.id=e.category_id';

  Future<T> _report<T>(Future<T> Function() query) async {
    try {
      return await _db.transaction(query);
    } on SqliteException catch (error) {
      if (error.message.toLowerCase().contains('integer overflow')) {
        throw const ExpenseException(ExpenseFailure.reportingOverflow);
      }
      rethrow;
    }
  }

  @override
  Future<ExpenseSummary> summary(ExpenseFilter filter) async {
    _access.require(AccessAction.manageExpenses);
    return _report(() async {
      final currency = filter.currency;
      if (currency == null) {
        throw const ExpenseException(ExpenseFailure.invalidInput);
      }
      final predicate = _predicate(filter);
      final row = await _db.customSelect('''
SELECT COUNT(*) AS total,
 COALESCE(SUM(CASE WHEN e.reversal_of IS NULL THEN e.amount_minor ELSE 0 END),0) AS gross,
 COALESCE(SUM(CASE WHEN e.reversal_of IS NOT NULL THEN e.amount_minor ELSE 0 END),0) AS refunds,
 COALESCE(SUM(CASE WHEN e.reversal_of IS NULL AND e.payment_kind='cash' THEN e.amount_minor ELSE 0 END),0) AS cash_gross
 FROM $_source WHERE ${predicate.sql}
''', variables: predicate.args).getSingle();
      final categories = await _db
          .customSelect(
            'SELECT c.name,SUM($_signed) AS net FROM $_source WHERE ${predicate.sql} GROUP BY c.id,c.name ORDER BY ABS(net) DESC,c.id LIMIT 5',
            variables: predicate.args,
          )
          .get();
      return ExpenseSummary(
        gross: Money(row.read<int>('gross'), currency),
        refunds: Money(row.read<int>('refunds'), currency),
        cashGross: Money(row.read<int>('cash_gross'), currency),
        count: row.read<int>('total'),
        categories: [
          for (final c in categories)
            ExpenseCategoryTotal(
              c.read<String>('name'),
              Money(c.read<int>('net'), currency),
            ),
        ],
      );
    });
  }

  @override
  Future<List<ExpenseBucket>> trend(
    Currency currency,
    ExpenseTrendPeriod period,
  ) async {
    _access.require(AccessAction.manageExpenses);
    return _report(() async {
      final now = _clock.nowUtc().toLocal();
      final allYears = period == ExpenseTrendPeriod.allYears;
      final count = switch (period) {
        ExpenseTrendPeriod.threeMonths => 3,
        ExpenseTrendPeriod.sixMonths => 6,
        ExpenseTrendPeriod.year => 12,
        ExpenseTrendPeriod.allYears => 1,
      };
      final bounds = <(DateTime, DateTime)>[];
      if (allYears) {
        final range = await _db
            .customSelect(
              'SELECT MIN(recorded_at) AS first,MAX(recorded_at) AS last FROM expense_records WHERE store_id=? AND currency_code=? AND fraction_digits=?',
              variables: [
                Variable.withString(_store.id),
                Variable.withString(currency.code),
                Variable.withInt(currency.fractionDigits),
              ],
            )
            .getSingle();
        final first = range.readNullable<int>('first');
        final last = range.readNullable<int>('last');
        if (first == null || last == null) {
          return <ExpenseBucket>[];
        }
        final firstYear = DateTime.fromMillisecondsSinceEpoch(
          first,
          isUtc: true,
        ).toLocal().year;
        final lastYear = DateTime.fromMillisecondsSinceEpoch(
          last,
          isUtc: true,
        ).toLocal().year;
        final endYear = lastYear > now.year ? lastYear : now.year;
        // Invalid device dates must not allocate an unbounded chart.
        if (endYear - firstYear > 200) {
          throw const ExpenseException(ExpenseFailure.invalidInput);
        }
        for (var year = firstYear; year <= endYear; year++) {
          bounds.add((DateTime(year), DateTime(year + 1)));
        }
      } else {
        for (var offset = count - 1; offset >= 0; offset--) {
          bounds.add((
            DateTime(now.year, now.month - offset),
            DateTime(now.year, now.month - offset + 1),
          ));
        }
      }
      final buckets = <ExpenseBucket>[];
      // One indexed range aggregate per bucket, in bounded SQL batches. Using
      // local calendar boundaries avoids SQLite's platform-specific localtime.
      for (var i = 0; i < bounds.length; i += 64) {
        final batch = bounds.skip(i).take(64).toList(growable: false);
        final placeholders = List<String>.filled(
          batch.length,
          '(?,?,?)',
        ).join(',');
        final rows = await _db
            .customSelect(
              '''
WITH periods(idx,start_ms,end_ms) AS (VALUES $placeholders)
SELECT p.idx,COALESCE(SUM($_signed),0) AS net
 FROM periods p LEFT JOIN expense_records e ON e.store_id=? AND e.currency_code=? AND e.fraction_digits=?
 AND e.recorded_at>=p.start_ms AND e.recorded_at<p.end_ms
 GROUP BY p.idx ORDER BY p.idx
''',
              variables: [
                for (var j = 0; j < batch.length; j++) ...[
                  Variable.withInt(j),
                  Variable.withInt(batch[j].$1.millisecondsSinceEpoch),
                  Variable.withInt(batch[j].$2.millisecondsSinceEpoch),
                ],
                Variable.withString(_store.id),
                Variable.withString(currency.code),
                Variable.withInt(currency.fractionDigits),
              ],
            )
            .get();
        for (final row in rows) {
          final (start, until) = batch[row.read<int>('idx')];
          buckets.add(
            ExpenseBucket(start, until, Money(row.read<int>('net'), currency)),
          );
        }
      }
      return buckets;
    });
  }

  Future<Expense?> _find(String id) async {
    final row = await _db
        .customSelect(
          '$_select WHERE e.store_id=? AND e.id=?',
          variables: [Variable.withString(_store.id), Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<ExpenseCashContext> cashContext() async {
    _access.require(AccessAction.manageExpenses);
    return _db.transaction(() {
      _access.require(AccessAction.manageExpenses);
      return _readCash();
    });
  }

  Future<ExpenseCashContext> _readCash() async {
    final row = await _db
        .customSelect(
          '''
SELECT s.id,s.currency_code,s.fraction_digits,s.opening_minor+t.cash_sales+t.deposits-t.withdrawals AS available
 FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id
 WHERE s.store_id=? AND s.closed_at IS NULL
''',
          variables: [Variable.withString(_store.id)],
        )
        .getSingleOrNull();
    final pending =
        await _db
            .customSelect(
              "SELECT 1 FROM checkout_attempt_records WHERE store_id=? AND state='open' UNION ALL SELECT 1 FROM sale_return_attempts WHERE store_id=? AND state='open' LIMIT 1",
              variables: [
                Variable.withString(_store.id),
                Variable.withString(_store.id),
              ],
            )
            .getSingleOrNull() !=
        null;
    return ExpenseCashContext(
      row?.read<int>('id'),
      row == null
          ? null
          : Money(
              row.read<int>('available'),
              Currency(
                row.read<String>('currency_code'),
                row.read<int>('fraction_digits'),
              ),
            ),
      pending,
    );
  }

  Future<void> _checkCash(
    int? sessionId,
    Money amount, {
    required bool reversal,
  }) async {
    final cash = await _readCash();
    final available = cash.available;
    if (sessionId == null ||
        sessionId != cash.sessionId ||
        available == null ||
        available.currency != amount.currency) {
      throw const ExpenseException(ExpenseFailure.cashRequired);
    }
    if (cash.pendingCheckout) {
      throw const ExpenseException(ExpenseFailure.pendingCheckout);
    }
    if (!reversal && amount.minorUnits > available.minorUnits) {
      throw const ExpenseException(ExpenseFailure.insufficientCash);
    }
    if (reversal &&
        !await cashSessionHasCapacity(_db, _store.id, amount.minorUnits)) {
      throw const ExpenseException(ExpenseFailure.cashCapacity);
    }
  }

  Future<void> _insert(
    ExpenseInput input,
    String description,
    String? reference, {
    String? reversalOf,
    ExpenseNature? reversalNature,
  }) async {
    if (input.id.length != 36 ||
        input.amount.minorUnits <= 0 ||
        (input.payment != PaymentKind.cash && input.cashSessionId != null)) {
      throw const ExpenseException(ExpenseFailure.invalidInput);
    }
    // Replaying the same command never creates a second expense/movement.
    final existing = await _find(input.id);
    if (existing != null) {
      if (existing.category.id == input.categoryId &&
          existing.description == description &&
          existing.reference == reference &&
          existing.amount == input.amount &&
          existing.payment == input.payment &&
          existing.cashSessionId == input.cashSessionId &&
          existing.reversalOf == reversalOf) {
        return;
      }
      throw const ExpenseException(ExpenseFailure.stale);
    }
    await _epoch();
    if (reversalOf == null && input.amount.currency != _currency) {
      throw const ExpenseException(ExpenseFailure.stale);
    }
    var nature = reversalNature ?? ExpenseNature.unclassified;
    if (reversalOf == null) {
      final category = await _db
          .customSelect(
            'SELECT nature FROM expense_categories WHERE store_id=? AND id=? AND archived=0',
            variables: [
              Variable.withString(_store.id),
              Variable.withInt(input.categoryId),
            ],
          )
          .getSingleOrNull();
      if (category == null) {
        throw const ExpenseException(ExpenseFailure.categoryUnavailable);
      }
      nature = ExpenseNature.values.byName(category.read<String>('nature'));
    }
    if (input.payment == PaymentKind.cash) {
      await _checkCash(
        input.cashSessionId,
        input.amount,
        reversal: reversalOf != null,
      );
    }
    await _db.customStatement(
      '''
INSERT INTO expense_records(id,store_id,device_id,category_id,description,reference,amount_minor,currency_code,fraction_digits,currency_epoch,payment_kind,recorded_at,reversal_of,cash_session_id,nature)
VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
''',
      [
        input.id,
        _store.id,
        _store.deviceId,
        input.categoryId,
        description,
        reference,
        input.amount.minorUnits,
        input.amount.currency.code,
        input.amount.currency.fractionDigits,
        _store.currencyEpoch,
        input.payment.name,
        _clock.nowUtc().millisecondsSinceEpoch,
        reversalOf,
        input.cashSessionId,
        nature.name,
      ],
    );
  }

  @override
  Future<void> record(ExpenseInput input) => _db.transaction(() async {
    _access.require(AccessAction.manageExpenses);
    final description = _text(input.description, 240);
    final raw = input.reference?.trim();
    final reference = raw == null || raw.isEmpty ? null : _text(raw, 120);
    await _insert(input, description, reference);
  });

  @override
  Future<void> reverse(
    Expense original,
    String id,
    String reason,
    int? cashSessionId,
  ) => _db.transaction(() async {
    _access.require(AccessAction.manageExpenses);
    final actual = await _find(original.id);
    if (actual == null || actual.isReversal) {
      throw const ExpenseException(ExpenseFailure.stale);
    }
    if (actual.reversed && await _find(id) == null) {
      throw const ExpenseException(ExpenseFailure.alreadyReversed);
    }
    await _insert(
      ExpenseInput(
        id: id,
        categoryId: actual.category.id,
        description: reason,
        amount: actual.amount,
        payment: actual.payment,
        cashSessionId: cashSessionId,
      ),
      _text(reason, 240),
      null,
      reversalOf: actual.id,
      reversalNature: actual.nature,
    );
  });
}
