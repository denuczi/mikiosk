import 'dart:convert';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';
import 'package:crypto/crypto.dart';

import '../../../core/data/commercial_audit.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/price_calculation.dart';
import '../domain/sale_payments.dart';
import '../domain/sale_return.dart';
import '../domain/sales_repository.dart';

final class DriftSaleReturnRepository implements SaleReturnRepository {
  const DriftSaleReturnRepository(
    this._db,
    this._sales,
    this._store,
    this._clock,
    this._ids, {
    required this._access,
  });
  final CommercialAccess _access;
  final AppDatabase _db;
  final SalesRepository _sales;
  final StoreConfiguration _store;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  String newId() => _ids.next();

  @override
  Future<SaleReturnState> load(String saleId) async {
    _access.require(AccessAction.readOperationalSales);
    return _db.transaction(() {
      _access.require(AccessAction.readOperationalSales);
      return _load(saleId);
    });
  }

  Future<SaleReturnState> _load(String saleId) async {
    final sale = await _sales.find(_store.id, saleId);
    if (sale == null) {
      throw const SaleReturnException(SaleReturnFailure.unavailable);
    }
    final variables = [Variable.withString(saleId)];
    final totals = await _db
        .customSelect(
          'SELECT COUNT(*) AS count,COALESCE(SUM(total_minor),0) AS refunded FROM sale_returns WHERE sale_id=?',
          variables: variables,
        )
        .getSingle();
    final lines = await _db
        .customSelect(
          'SELECT position,SUM(quantity) AS quantity,SUM(restock_steps) AS restocked FROM sale_return_lines WHERE sale_id=? GROUP BY position',
          variables: variables,
        )
        .get();
    final recent = await _db
        .customSelect(
          'SELECT id,kind,recorded_at,total_minor,reason FROM sale_returns WHERE sale_id=? ORDER BY recorded_at DESC,id DESC LIMIT 30',
          variables: variables,
        )
        .get();
    return SaleReturnState(
      sale,
      Map<int, ReturnProgress>.unmodifiable({
        for (final row in lines)
          row.read<int>('position'): (
            quantity: row.read<int>('quantity'),
            restocked: row.read<int>('restocked'),
          ),
      }),
      totals.read<int>('count'),
      totals.read<int>('refunded'),
      List<ReturnEvent>.unmodifiable([
        for (final row in recent)
          (
            id: row.read<String>('id'),
            kind: SaleReturnKind.values.byName(row.read<String>('kind')),
            recordedAt: row.read<int>('recorded_at'),
            totalMinor: row.read<int>('total_minor'),
            reason: row.read<String>('reason'),
          ),
      ]),
    );
  }

  @override
  Future<SaleReturnPlan> preview(
    String saleId,
    SaleReturnKind kind,
    List<ReturnSelection> selections,
  ) async {
    _access.require(AccessAction.readOperationalSales);
    return _db.transaction(() async {
      _access.require(AccessAction.readOperationalSales);
      return _visiblePlan(await _plan(saleId, kind, selections));
    });
  }

  Future<SaleReturnPlan> _plan(
    String saleId,
    SaleReturnKind kind,
    List<ReturnSelection> selections, {
    String? attemptId,
  }) async {
    if (await readCurrencyEpoch(_db) != _store.currencyEpoch) {
      throw const SaleReturnException(SaleReturnFailure.stale);
    }
    final open = await _pendingRow();
    if (open != null && open.read<String>('id') != attemptId) {
      throw const SaleReturnException(SaleReturnFailure.pendingReturn);
    }
    final state = await _load(saleId);
    if (state.hasCredit) {
      throw const SaleReturnException(SaleReturnFailure.creditSale);
    }
    final sale = state.sale;
    final currency = sale.quote.header.currency;
    final pending = await _db
        .customSelect(
          "SELECT 1 FROM checkout_attempt_records WHERE store_id=? AND state='open' LIMIT 1",
          variables: [Variable.withString(_store.id)],
        )
        .getSingleOrNull();
    if (pending != null) {
      throw const SaleReturnException(SaleReturnFailure.pendingCheckout);
    }
    if (selections.isEmpty ||
        selections.length > sale.quote.lines.length ||
        (kind == SaleReturnKind.cancellation &&
            (state.count != 0 ||
                selections.length != sale.quote.lines.length))) {
      throw const SaleReturnException(SaleReturnFailure.invalidSelection);
    }
    final sorted = selections.toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final positions = <int>{};
    final restockIds = <String>[];
    for (final selection in sorted) {
      final position = selection.position;
      if (position < 0 ||
          position >= sale.quote.lines.length ||
          !positions.add(position) ||
          selection.quantity <= 0 ||
          selection.quantity > state.remaining(position) ||
          (kind == SaleReturnKind.cancellation &&
              selection.quantity != state.remaining(position))) {
        throw const SaleReturnException(SaleReturnFailure.invalidSelection);
      }
      if (selection.restock) {
        restockIds.add(sale.quote.lines[position].productId);
      }
    }
    final products = <String, CatalogProduct>{};
    for (var offset = 0; offset < restockIds.length; offset += 128) {
      final chunk = restockIds.skip(offset).take(128);
      final rows = await (_db.select(
        _db.catalogProducts,
      )..where((p) => p.id.isIn(chunk))).get();
      for (final row in rows) {
        products[row.id] = row;
      }
    }
    // Costs are not returned by the cashier-facing sales repository. Fetch
    // the original immutable snapshot inside the return transaction, never
    // the current catalog cost. This also works when resuming old attempts.
    final originalCosts = <int, int?>{};
    final showCosts = _access.allows(AccessAction.readProfitability);
    if (restockIds.isNotEmpty && !showCosts) {
      final rows = await _db
          .customSelect(
            'SELECT position, unit_cost_minor FROM sale_line_records WHERE sale_id=?',
            variables: [Variable.withString(saleId)],
          )
          .get();
      for (final row in rows) {
        originalCosts[row.read<int>('position')] = row.readNullable<int>(
          'unit_cost_minor',
        );
      }
    }
    final lines = <ReturnedLine>[];
    var total = Money(0, currency);
    for (final selection in sorted) {
      final position = selection.position;
      final original = sale.quote.lines[position];
      final progress = state.progress[position];
      final returned = progress?.quantity ?? 0;
      final amounts = ReturnAllocation.lineAmounts(
        original,
        returned,
        selection.quantity,
      );
      final net = amounts.netMinor;
      final tax = amounts.taxMinor;
      total = total + Money(net, currency) + Money(tax, currency);
      int? recoveredCost = 0;
      if (selection.restock) {
        final product = products[original.productId];
        if (product == null ||
            product.deletedAt != null ||
            product.unitCode != original.unit.code ||
            product.stockSteps >
                99999 * original.unit.scale - selection.quantity) {
          throw const SaleReturnException(SaleReturnFailure.stockUnavailable);
        }
        if (!showCosts && !originalCosts.containsKey(position)) {
          throw const SaleReturnException(SaleReturnFailure.stale);
        }
        final minor = originalCosts[position];
        final cost = showCosts
            ? original.unitCost
            : (minor == null ? null : Money(minor, currency));
        if (cost == null) {
          recoveredCost = null;
        } else {
          try {
            final historicalCost = PricingMath.extendedPrice(
              cost,
              ExactQuantity(original.quantity, original.unit),
            );
            recoveredCost = ReturnAllocation.slice(
              historicalCost.minorUnits,
              original.quantity,
              progress?.restocked ?? 0,
              selection.quantity,
            );
          } on RangeError {
            // An unknown/unrepresentable historical cost must never be invented.
            recoveredCost = null;
          }
        }
      }
      lines.add((
        position: position,
        quantity: selection.quantity,
        restocked: selection.restock ? selection.quantity : 0,
        netMinor: net,
        taxMinor: tax,
        recoveredCostMinor: recoveredCost,
      ));
    }
    final tenders = ReturnAllocation.tenders(
      sale,
      state.refundedMinor,
      total.minorUnits,
    );
    final cash = tenders
        .where((p) => p.kind == PaymentKind.cash)
        .fold(0, (sum, p) => sum + p.minor);
    int? sessionId;
    if (cash > 0) {
      final session = await _db
          .customSelect(
            '''
SELECT s.id,s.opened_at,s.currency_code,s.fraction_digits,s.currency_epoch,
 s.opening_minor+t.cash_sales+t.deposits-t.withdrawals AS available
FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id
WHERE s.store_id=? AND s.closed_at IS NULL
''',
            variables: [Variable.withString(_store.id)],
          )
          .getSingleOrNull();
      if (session == null ||
          session.read<String>('currency_code') != currency.code ||
          session.read<int>('fraction_digits') != currency.fractionDigits ||
          session.read<int>('currency_epoch') != _store.currencyEpoch) {
        throw const SaleReturnException(SaleReturnFailure.cashRequired);
      }
      if (session.read<int>('available') < cash) {
        throw const SaleReturnException(SaleReturnFailure.insufficientCash);
      }
      sessionId = session.read<int>('id');
    }
    final signature = jsonEncode([
      saleId,
      kind.name,
      _store.currencyEpoch,
      state.count,
      sessionId,
      for (final l in lines)
        [
          l.position,
          l.quantity,
          l.restocked,
          l.netMinor,
          l.taxMinor,
          l.recoveredCostMinor,
        ],
      [
        for (final p in tenders) [p.position, p.kind.name, p.minor],
      ],
    ]);
    return SaleReturnPlan(
      saleId: saleId,
      kind: kind,
      currency: currency,
      selections: List<ReturnSelection>.unmodifiable(sorted),
      lines: List<ReturnedLine>.unmodifiable(lines),
      tenders: tenders,
      total: total,
      previousCount: state.count,
      cashSessionId: sessionId,
      signature: signature,
    );
  }

  // Exclude costs from the public token too: a hash of low-entropy costs
  // would otherwise permit guessing the missing value. Full historical
  // signatures remain in SQLite and are validated during recovery.
  String _signatureToken(String signature) {
    final values = jsonDecode(signature) as List<Object?>;
    // The stored signature has five header fields, one entry per line,
    // and a final list of tenders. Preserve this historical layout.
    final lines = values.sublist(5, values.length - 1);
    final publicSignature = jsonEncode([
      ...values.take(5),
      for (final line in lines) (line as List<Object?>).take(5).toList(),
      values.last,
    ]);
    return sha256.convert(utf8.encode(publicSignature)).toString();
  }

  SaleReturnPlan _visiblePlan(SaleReturnPlan plan) => SaleReturnPlan(
    saleId: plan.saleId,
    kind: plan.kind,
    currency: plan.currency,
    selections: plan.selections,
    lines: _access.allows(AccessAction.readProfitability)
        ? plan.lines
        : List.unmodifiable([
            for (final line in plan.lines)
              (
                position: line.position,
                quantity: line.quantity,
                restocked: line.restocked,
                netMinor: line.netMinor,
                taxMinor: line.taxMinor,
                recoveredCostMinor: null,
              ),
          ]),
    tenders: plan.tenders,
    total: plan.total,
    previousCount: plan.previousCount,
    cashSessionId: plan.cashSessionId,
    signature: _signatureToken(plan.signature),
  );

  Future<QueryRow?> _pendingRow() => _db
      .customSelect(
        "SELECT * FROM sale_return_attempts WHERE store_id=? AND state='open'",
        variables: [Variable.withString(_store.id)],
      )
      .getSingleOrNull();

  @override
  Future<String?> pendingSaleId() async {
    _access.require(AccessAction.readOperationalSales);
    return (await _pendingRow())?.read<String>('sale_id');
  }

  Future<PendingSaleReturn> _decode(QueryRow row) async {
    final id = row.read<String>('id');
    final selections = <ReturnSelection>[];
    final payload = jsonDecode(row.read<String>('selections')) as List<Object?>;
    for (final raw in payload) {
      final entry = raw as List<Object?>;
      selections.add((
        position: entry[0] as int,
        quantity: entry[1] as int,
        restock: entry[2] as bool,
      ));
    }
    final plan = await _plan(
      row.read<String>('sale_id'),
      SaleReturnKind.values.byName(row.read<String>('kind')),
      selections,
      attemptId: id,
    );
    if (plan.signature != row.read<String>('signature')) {
      throw const SaleReturnException(SaleReturnFailure.stale);
    }
    return PendingSaleReturn(
      id,
      _visiblePlan(plan),
      row.read<String>('reason'),
      row.read<int>('confirmed') == 1,
    );
  }

  @override
  Future<PendingSaleReturn?> pending(String saleId) =>
      _db.transaction(() async {
        _access.require(AccessAction.readOperationalSales);
        final row = await _pendingRow();
        if (row == null || row.read<String>('sale_id') != saleId) return null;
        return _decode(row);
      });

  String _note(String id, String reason) {
    final note = reason.trim();
    if (id.length != 36 ||
        note.isEmpty ||
        note.length > 240 ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(note)) {
      throw const SaleReturnException(SaleReturnFailure.invalidReason);
    }
    return note;
  }

  @override
  Future<PendingSaleReturn> prepare(
    SaleReturnPlan expected,
    String id,
    String reason, {
    OperationApproval? approval,
  }) => _db.transaction(() async {
    _access.require(AccessAction.readOperationalSales);
    final note = _note(id, reason);
    final open = await _pendingRow();
    if (open != null) {
      if (open.read<String>('id') == id &&
          _signatureToken(open.read<String>('signature')) ==
              expected.signature &&
          open.read<String>('reason') == note) {
        return _decode(open);
      }
      throw const SaleReturnException(SaleReturnFailure.pendingReturn);
    }
    final current = await _plan(
      expected.saleId,
      expected.kind,
      expected.selections,
    );
    if (_signatureToken(current.signature) != expected.signature) {
      throw const SaleReturnException(SaleReturnFailure.stale);
    }
    final source = await _db
        .customSelect(
          'SELECT finalized_at FROM sale_records WHERE id=?',
          variables: [Variable.withString(current.saleId)],
        )
        .getSingle();
    final now = _clock.nowUtc().millisecondsSinceEpoch;
    var preparedAt = source.read<int>('finalized_at');
    if (current.cashSessionId case final sessionId?) {
      final session = await _db
          .customSelect(
            'SELECT opened_at FROM cash_sessions WHERE id=?',
            variables: [Variable.withInt(sessionId)],
          )
          .getSingle();
      final opened = session.read<int>('opened_at');
      if (opened > preparedAt) preparedAt = opened;
    }
    if (now > preparedAt) preparedAt = now;
    final approver = _access.authorize(
      saleReturnApproval(_visiblePlan(current), id, note),
      approval,
    );
    final actor = _access.captureActor(AccessAction.refundOrVoid);
    await _db.customStatement(
      "INSERT INTO sale_return_attempts(id,store_id,sale_id,kind,selections,signature,reason,prepared_at,state,confirmed) VALUES(?,?,?,?,?,?,?,?,'open',0)",
      [
        id,
        _store.id,
        current.saleId,
        current.kind.name,
        jsonEncode([
          for (final s in current.selections)
            [s.position, s.quantity, s.restock],
        ]),
        current.signature,
        note,
        preparedAt,
      ],
    );
    await recordCommercialEvent(
      _db,
      kind: 'return_prepared',
      resourceId: id,
      actor: actor?.snapshot,
      approver: approver?.snapshot,
      occurredAt: preparedAt,
    );
    return PendingSaleReturn(id, _visiblePlan(current), note, false);
  });

  @override
  Future<void> abandon(String id, {required bool noRefundMade}) =>
      _db.transaction(() async {
        _access.require(AccessAction.readOperationalSales);
        if (!noRefundMade) {
          throw const SaleReturnException(SaleReturnFailure.notConfirmed);
        }
        final actor = _access.captureActor(AccessAction.readOperationalSales);
        final changed = await _db.customUpdate(
          "UPDATE sale_return_attempts SET state='abandoned' WHERE id=? AND store_id=? AND state='open' AND confirmed=0",
          variables: [Variable.withString(id), Variable.withString(_store.id)],
        );
        if (changed != 1) {
          throw const SaleReturnException(SaleReturnFailure.stale);
        }
        await recordCommercialEvent(
          _db,
          kind: 'return_abandoned',
          resourceId: id,
          actor: actor?.snapshot,
          occurredAt: _clock.nowUtc().millisecondsSinceEpoch,
        );
      });

  @override
  Future<void> commit(
    SaleReturnPlan expected,
    String id,
    String reason, {
    required bool confirmed,
  }) async {
    _access.require(AccessAction.readOperationalSales);
    if (!confirmed) {
      throw const SaleReturnException(SaleReturnFailure.notConfirmed);
    }
    final note = _note(id, reason);
    // Persist the merchant's acknowledgement independently of finalization.
    // A failed finalization is recoverable without paying the customer again.
    final alreadyDone = await _db.transaction(() async {
      _access.require(AccessAction.readOperationalSales);
      final existing = await _db
          .customSelect(
            'SELECT r.sale_id,r.reason,r.request_signature FROM sale_returns r JOIN sale_records s ON s.id=r.sale_id WHERE r.id=? AND s.store_id=?',
            variables: [
              Variable.withString(id),
              Variable.withString(_store.id),
            ],
          )
          .getSingleOrNull();
      if (existing != null) {
        if (existing.read<String>('sale_id') == expected.saleId &&
            existing.read<String>('reason') == note &&
            _signatureToken(existing.read<String>('request_signature')) ==
                expected.signature) {
          return true;
        }
        throw const SaleReturnException(SaleReturnFailure.stale);
      }
      final open = await _pendingRow();
      if (open == null ||
          open.read<String>('id') != id ||
          _signatureToken(open.read<String>('signature')) !=
              expected.signature ||
          open.read<String>('reason') != note) {
        throw const SaleReturnException(SaleReturnFailure.stale);
      }
      if (open.read<int>('confirmed') == 0) {
        _access.require(AccessAction.readOperationalSales);
        final actor = _access.captureActor(AccessAction.readOperationalSales);
        await recordCommercialEvent(
          _db,
          kind: 'return_confirmed',
          resourceId: id,
          actor: actor?.snapshot,
          occurredAt: _clock.nowUtc().millisecondsSinceEpoch,
        );
        await _db.customStatement(
          'UPDATE sale_return_attempts SET confirmed=1 WHERE id=?',
          [id],
        );
      }
      return false;
    });
    if (alreadyDone) return;
    await _finish(expected, id, note);
  }

  Future<void> _finish(
    SaleReturnPlan expected,
    String id,
    String note,
  ) => _db.transaction(() async {
    final existing = await _db
        .customSelect(
          'SELECT r.sale_id,r.reason,r.request_signature FROM sale_returns r JOIN sale_records s ON s.id=r.sale_id WHERE r.id=? AND s.store_id=?',
          variables: [Variable.withString(id), Variable.withString(_store.id)],
        )
        .getSingleOrNull();
    if (existing != null) {
      if (existing.read<String>('sale_id') == expected.saleId &&
          existing.read<String>('reason') == note &&
          _signatureToken(existing.read<String>('request_signature')) ==
              expected.signature) {
        return;
      }
      throw const SaleReturnException(SaleReturnFailure.stale);
    }
    final current = await _plan(
      expected.saleId,
      expected.kind,
      expected.selections,
      attemptId: id,
    );
    if (_signatureToken(current.signature) != expected.signature) {
      throw const SaleReturnException(SaleReturnFailure.stale);
    }
    final attempt = await _pendingRow();
    if (attempt == null ||
        attempt.read<String>('id') != id ||
        attempt.read<String>('signature') != current.signature ||
        attempt.read<int>('confirmed') != 1) {
      throw const SaleReturnException(SaleReturnFailure.stale);
    }
    final clockNow = _clock.nowUtc().millisecondsSinceEpoch;
    final preparedAt = attempt.read<int>('prepared_at');
    final now = clockNow < preparedAt ? preparedAt : clockNow;
    _access.require(AccessAction.readOperationalSales);
    final actor = _access.captureActor(AccessAction.readOperationalSales);
    // Header insertion seals the staged children and applies the stock and cash
    // movements via triggers. The transaction rolls back on any failure.
    await _db.batch((batch) {
      for (final l in current.lines) {
        batch.customStatement(
          'INSERT INTO sale_return_lines(return_id,sale_id,position,quantity,restock_steps,net_minor,tax_minor,recovered_cost_minor) VALUES(?,?,?,?,?,?,?,?)',
          [
            id,
            current.saleId,
            l.position,
            l.quantity,
            l.restocked,
            l.netMinor,
            l.taxMinor,
            l.recoveredCostMinor,
          ],
        );
      }
      for (final p in current.tenders) {
        batch.customStatement(
          'INSERT INTO sale_return_payments(return_id,sale_id,position,amount_minor) VALUES(?,?,?,?)',
          [id, current.saleId, p.position, p.minor],
        );
      }
    });
    await _db.customInsert(
      'INSERT INTO sale_returns(id,sale_id,kind,recorded_at,device_id,currency_epoch,total_minor,reason,request_signature,cash_session_id) VALUES(?,?,?,?,?,?,?,?,?,?)',
      variables: [
        Variable.withString(id),
        Variable.withString(current.saleId),
        Variable.withString(current.kind.name),
        Variable.withInt(now),
        Variable.withString(_store.deviceId),
        Variable.withInt(_store.currencyEpoch),
        Variable.withInt(current.total.minorUnits),
        Variable.withString(note),
        Variable.withString(current.signature),
        Variable<int>(current.cashSessionId),
      ],
      updates: {_db.catalogProducts},
    );
    await _db.customStatement(
      "UPDATE sale_return_attempts SET state='completed' WHERE id=?",
      [id],
    );
    await recordCommercialEvent(
      _db,
      kind: 'return_completed',
      resourceId: id,
      actor: actor?.snapshot,
      occurredAt: now,
    );
  });
}
