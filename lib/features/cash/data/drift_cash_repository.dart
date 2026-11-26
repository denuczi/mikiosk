import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/commercial_audit.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/data/cash_register_guard.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/money.dart';
import '../../settings/domain/store_configuration.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/cash_session.dart';

final class DriftCashRepository implements CashRepository {
  const DriftCashRepository(
    this._db,
    this._store,
    this._currency,
    this._clock, {
    required this._access,
  });
  final CommercialAccess _access;
  final AppDatabase _db;
  final StoreConfiguration _store;
  final Currency _currency;
  final Clock _clock;
  static const pageSize = CashRepository.pageSize;
  static const _query =
      'SELECT s.*,t.sale_count,t.cash_sales,t.noncash_sales,t.credit_sales,t.movement_count,t.deposits,t.withdrawals FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id';

  Currency _readCurrency(QueryRow row) => Currency(
    row.read<String>('currency_code'),
    row.read<int>('fraction_digits'),
  );

  CashSession _map(QueryRow row) {
    final currency = _readCurrency(row);
    Money money(String key) => Money(row.read<int>(key), currency);
    final counted = row.readNullable<int>('counted_minor');
    final session = CashSession(
      id: row.read<int>('id'),
      openedAt: row.read<int>('opened_at'),
      opening: money('opening_minor'),
      cashSales: money('cash_sales'),
      nonCashSales: money('noncash_sales'),
      creditSales: money('credit_sales'),
      deposits: money('deposits'),
      withdrawals: money('withdrawals'),
      saleCount: row.read<int>('sale_count'),
      movementCount: row.read<int>('movement_count'),
      closedAt: row.readNullable<int>('closed_at'),
      counted: counted == null ? null : Money(counted, currency),
      closingNote: row.readNullable<String>('closing_note'),
    );
    if (!session.isOpen &&
        session.expected.minorUnits != row.read<int>('expected_minor')) {
      throw StateError('Cash closing does not reconcile');
    }
    return session;
  }

  @override
  Future<CashSession?> current() async {
    _access.require(AccessAction.openCloseCash);
    final row = await _db
        .customSelect(
          '$_query WHERE s.store_id=? AND s.closed_at IS NULL',
          variables: [Variable.withString(_store.id)],
        )
        .getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<List<CashSession>> history({int? beforeId}) async {
    _access.require(AccessAction.openCloseCash);
    return (await _db
            .customSelect(
              '$_query WHERE s.store_id=? AND s.closed_at IS NOT NULL ${beforeId == null ? '' : 'AND s.id<?'} ORDER BY s.id DESC LIMIT ${pageSize + 1}',
              variables: [
                Variable.withString(_store.id),
                if (beforeId != null) Variable.withInt(beforeId),
              ],
            )
            .get())
        .map(_map)
        .toList(growable: false);
  }

  @override
  Future<List<CashMovement>> movements(
    CashSession session, {
    int? beforeId,
  }) async {
    _access.require(AccessAction.openCloseCash);
    return (await _db
            .customSelect(
              '''
SELECT m.*,s.currency_code,s.fraction_digits,e.seq AS expense_seq,rl.return_id AS return_id FROM cash_movements m JOIN cash_sessions s ON s.id=m.session_id
 LEFT JOIN expense_cash_links l ON l.movement_id=m.id LEFT JOIN expense_records e ON e.id=l.expense_id
 LEFT JOIN sale_return_cash_links rl ON rl.movement_id=m.id
 WHERE s.store_id=? AND s.id=? ${beforeId == null ? '' : 'AND m.id<?'} ORDER BY m.id DESC LIMIT ${pageSize + 1}
''',
              variables: [
                Variable.withString(_store.id),
                Variable.withInt(session.id),
                if (beforeId != null) Variable.withInt(beforeId),
              ],
            )
            .get())
        .map(
          (r) => CashMovement(
            r.read<int>('id'),
            CashMovementKind.values.byName(r.read<String>('kind')),
            Money(r.read<int>('amount_minor'), _readCurrency(r)),
            r.read<String>('reason'),
            r.read<int>('recorded_at'),
            expenseSequence: r.readNullable<int>('expense_seq'),
            saleReturnId: r.readNullable<String>('return_id'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<bool> hasPendingCheckout() async {
    _access.require(AccessAction.openCloseCash);
    return (await _db
            .customSelect(
              "SELECT 1 FROM checkout_attempt_records WHERE store_id=? AND state='open' UNION ALL SELECT 1 FROM sale_return_attempts WHERE store_id=? AND state='open' LIMIT 1",
              variables: [
                Variable.withString(_store.id),
                Variable.withString(_store.id),
              ],
            )
            .getSingleOrNull()) !=
        null;
  }

  Future<void> _checkPending() async {
    if (await hasPendingCheckout()) {
      throw const CashException(CashFailure.pendingCheckout);
    }
  }

  @override
  Future<Map<PaymentKind, Money>> paymentBreakdown(CashSession session) async {
    _access.require(AccessAction.openCloseCash);
    final rows = await _db
        .customSelect(
          '''
SELECT p.kind, s.currency_code, s.fraction_digits, SUM(p.applied_minor) AS amount
 FROM cash_session_sales l JOIN cash_sessions s ON s.id=l.session_id
 JOIN sale_payment_records p ON p.sale_id=l.sale_id
 WHERE s.store_id=? AND s.id=? GROUP BY p.kind
''',
          variables: [
            Variable.withString(_store.id),
            Variable.withInt(session.id),
          ],
        )
        .get();
    return Map<PaymentKind, Money>.unmodifiable({
      for (final row in rows)
        PaymentKind.values.byName(row.read<String>('kind')): Money(
          row.read<int>('amount'),
          _readCurrency(row),
        ),
    });
  }

  @override
  Future<List<CashSale>> sales(CashSession session, {String? beforeId}) async {
    _access.require(AccessAction.openCloseCash);
    final rows = await _db
        .customSelect(
          '''
SELECT r.id,r.finalized_at,r.total_minor,COALESCE(r.credit_minor,0) AS credit_minor,s.currency_code,s.fraction_digits
 FROM cash_session_sales l JOIN cash_sessions s ON s.id=l.session_id
 JOIN sale_records r ON r.id=l.sale_id
 WHERE s.store_id=? AND s.id=? ${beforeId == null ? '' : 'AND l.sale_id<?'}
 ORDER BY l.sale_id DESC LIMIT ${pageSize + 1}
''',
          variables: [
            Variable.withString(_store.id),
            Variable.withInt(session.id),
            if (beforeId != null) Variable.withString(beforeId),
          ],
        )
        .get();
    return rows
        .map(
          (row) => CashSale(
            row.read<String>('id'),
            row.read<int>('finalized_at'),
            Money(row.read<int>('total_minor'), _readCurrency(row)),
            Money(row.read<int>('credit_minor'), _readCurrency(row)),
          ),
        )
        .toList(growable: false);
  }

  Future<void> _checkEpoch() => requireCurrencyEpoch(_db, _store.currencyEpoch);
  int get _now => _clock.nowUtc().millisecondsSinceEpoch;
  void _amount(Money amount, {bool positive = false}) {
    if (amount.currency != _currency ||
        amount.minorUnits < 0 ||
        (positive && amount.minorUnits == 0)) {
      throw const CashException(CashFailure.invalidAmount);
    }
  }

  String? _reason(String raw, {required bool required}) {
    final value = raw.trim();
    if ((required && value.isEmpty) ||
        value.length > 240 ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
      throw const CashException(CashFailure.invalidReason);
    }
    return value.isEmpty ? null : value;
  }

  Future<CashSession> _requireCurrent(CashSession expected) async {
    await _checkEpoch();
    final actual = await current();
    if (actual == null ||
        actual.id != expected.id ||
        actual.currency != _currency ||
        actual.saleCount != expected.saleCount ||
        actual.movementCount != expected.movementCount ||
        actual.cashSales != expected.cashSales ||
        actual.nonCashSales != expected.nonCashSales ||
        actual.creditSales != expected.creditSales ||
        actual.deposits != expected.deposits ||
        actual.withdrawals != expected.withdrawals) {
      throw const CashException(CashFailure.stale);
    }
    return actual;
  }

  @override
  Future<void> open(Money opening) => _db.transaction(() async {
    _access.require(AccessAction.openCloseCash);
    await _checkEpoch();
    await _checkPending();
    _amount(opening);
    if (await current() != null) throw const CashException(CashFailure.stale);
    _access.require(AccessAction.openCloseCash);
    final actor = _access.captureActor(AccessAction.openCloseCash);
    final now = _now;
    final id = await _db.customInsert(
      'INSERT INTO cash_sessions(store_id,device_id,currency_code,fraction_digits,currency_epoch,opened_at,opening_minor) VALUES (?,?,?,?,?,?,?)',
      variables: [
        Variable.withString(_store.id),
        Variable.withString(_store.deviceId),
        Variable.withString(_currency.code),
        Variable.withInt(_currency.fractionDigits),
        Variable.withInt(_store.currencyEpoch),
        Variable.withInt(now),
        Variable.withInt(opening.minorUnits),
      ],
    );
    await recordCommercialEvent(
      _db,
      kind: 'cash_open',
      resourceId: '$id',
      actor: actor?.snapshot,
      occurredAt: now,
    );
  });

  @override
  Future<void> move(
    CashSession session,
    CashMovementKind kind,
    Money amount,
    String reason, {
    OperationApproval? approval,
  }) => _db.transaction(() async {
    _access.require(AccessAction.openCloseCash);
    final actual = await _requireCurrent(session);
    await _checkPending();
    _amount(amount, positive: true);
    final description = _reason(reason, required: true)!;
    if (kind == CashMovementKind.withdrawal &&
        amount.minorUnits > actual.expected.minorUnits) {
      throw const CashException(CashFailure.insufficientCash);
    }
    // Verify the exact arithmetic before committing a deposit.
    if (kind == CashMovementKind.deposit) {
      if (!await cashSessionHasCapacity(_db, _store.id, amount.minorUnits)) {
        throw const CashException(CashFailure.invalidAmount);
      }
    }
    final approver = _access.authorize(
      cashMovementApproval(actual, kind, amount, description),
      approval,
    );
    final actor = _access.captureActor(AccessAction.manualCashMovement);
    final now = _now;
    final id = await _db.customInsert(
      'INSERT INTO cash_movements(session_id,kind,amount_minor,reason,recorded_at) VALUES (?,?,?,?,?)',
      variables: [
        Variable.withInt(actual.id),
        Variable.withString(kind.name),
        Variable.withInt(amount.minorUnits),
        Variable.withString(description),
        Variable.withInt(now),
      ],
    );
    await recordCommercialEvent(
      _db,
      kind: 'cash_movement',
      resourceId: '$id',
      actor: actor?.snapshot,
      approver: approver?.snapshot,
      occurredAt: now,
    );
  });

  @override
  Future<void> close(CashSession session, Money counted, String note) =>
      _db.transaction(() async {
        _access.require(AccessAction.openCloseCash);
        final actual = await _requireCurrent(session);
        await _checkPending();
        _amount(counted);
        final description = _reason(note, required: counted != actual.expected);
        final now = _now;
        if (now < actual.openedAt) throw const CashException(CashFailure.stale);
        _access.require(AccessAction.openCloseCash);
        final actor = _access.captureActor(AccessAction.openCloseCash);
        await _db.customStatement(
          'UPDATE cash_sessions SET closed_at=?,counted_minor=?,expected_minor=?,closing_note=? WHERE id=? AND closed_at IS NULL',
          [
            now,
            counted.minorUnits,
            actual.expected.minorUnits,
            description,
            actual.id,
          ],
        );
        await recordCommercialEvent(
          _db,
          kind: 'cash_close',
          resourceId: '${actual.id}',
          actor: actor?.snapshot,
          occurredAt: now,
        );
      });
}
