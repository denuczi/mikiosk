import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../domain/sale_discount_approval.dart';
import '../../../core/data/commercial_audit.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/data/cash_register_guard.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../regional/domain/country_pack.dart';
import '../../settings/domain/store_configuration_repository.dart';
import '../../taxes/domain/tax_rule.dart';
import '../domain/checkout_attempt.dart';
import '../domain/sale_customer.dart';
import '../../customers/domain/customer.dart';
import '../domain/sale_payments.dart';
import '../domain/sale_quote.dart';
import '../domain/sales_repository.dart';
import '../domain/sale_history_filter.dart';
import 'checkout_attempt_codec.dart';
import 'drift_draft_repository.dart';
import 'sale_record_mapper.dart';
import 'sale_access_projection.dart';

/// All readers injected here must use the same AppDatabase instance, so the
/// quote is rebuilt inside the transaction against the authoritative records.
final class DriftSalesRepository
    implements SalesRepository, CheckoutRepository {
  const DriftSalesRepository({
    required AppDatabase database,
    required this._pack,
    required this._stores,
    required this._readPromotions,
    required this._readTaxes,
    required this._clock,
    required this._ids,
    this._currencyEpoch = 0,
    required this._access,
  }) : _db = database;
  final CommercialAccess _access;

  final int _currencyEpoch;

  final AppDatabase _db;
  final CountryPack _pack;
  final StoreConfigurationRepository _stores;
  final Future<List<PromotionRule>> Function() _readPromotions;
  final Future<List<TaxRule>> Function() _readTaxes;
  final Clock _clock;
  final IdGenerator _ids;

  bool get _showCosts => _access.allows(AccessAction.readProfitability);
  SaleQuote _visibleQuote(SaleQuote quote) =>
      _showCosts ? quote : operationalQuote(quote);
  RecordedSale _visibleSale(RecordedSale sale) =>
      _showCosts ? sale : operationalSale(sale);
  CheckoutAttempt _visibleAttempt(CheckoutAttempt attempt) =>
      _showCosts ? attempt : operationalAttempt(attempt);

  @override
  Future<SaleQuote> prepare(String storeId) => _db.transaction(() async {
    _access.require(AccessAction.sell);
    return _visibleQuote(
      await _quote(storeId, _clock.nowUtc().millisecondsSinceEpoch),
    );
  });

  Future<SaleQuote> _quote(String storeId, int now) async {
    await requireCurrencyEpoch(_db, _currencyEpoch);
    if (await _db
            .customSelect(
              "SELECT 1 FROM sale_return_attempts WHERE store_id=? AND state='open' LIMIT 1",
              variables: [Variable.withString(storeId)],
            )
            .getSingleOrNull() !=
        null) {
      throw const CheckoutException(CheckoutFailure.pendingReturn);
    }
    final store = await _stores.load();
    if (store == null ||
        store.id != storeId ||
        store.currencyCode != _pack.currency.code ||
        store.countryPackId != _pack.id ||
        store.countryPackVersion != _pack.version) {
      throw const CheckoutException(CheckoutFailure.storeMismatch);
    }
    if (await cashSessionRequired(_db, storeId)) {
      throw const CheckoutException(CheckoutFailure.cashSessionRequired);
    }
    final draft = await DriftDraftRepository(
      _db,
      access: _access,
    ).loadActive(storeId, _pack.currency);
    if (draft == null || draft.cart.isEmpty) {
      throw const CheckoutException(CheckoutFailure.noActiveDraft);
    }
    // Archived/disabled products cannot be sold. A price change does not
    // invalidate the draft's captured price, but a selling-unit change does.
    final ids = draft.cart.lines.keys.toList(growable: false);
    final unitCosts = <String, Money>{};
    for (var offset = 0; offset < ids.length; offset += 200) {
      final chunk = ids.skip(offset).take(200).toList(growable: false);
      final products =
          await (_db.select(_db.catalogProducts)..where(
                (row) =>
                    row.id.isIn(chunk) &
                    row.deletedAt.isNull() &
                    row.isActive.equals(true),
              ))
              .get();
      if (products.length != chunk.length ||
          products.any((product) {
            final line = draft.cart.lines[product.id]!;
            return product.unitCode != line.unit.code ||
                product.currencyCode != _pack.currency.code ||
                product.currencyFractionDigits != _pack.currency.fractionDigits;
          })) {
        throw const CheckoutException(CheckoutFailure.unavailableProduct);
      }
      if (products.any(
        (product) =>
            product.stockSteps - product.reservedSteps <
            draft.cart.lines[product.id]!.quantity,
      )) {
        throw const CheckoutException(CheckoutFailure.insufficientStock);
      }
      for (final product in products) {
        if (product.costMinor case final minor?) {
          unitCosts[product.id] = Money(minor, _pack.currency);
        }
      }
    }
    return SaleQuoteEngine.quote(
      draft: draft,
      store: store,
      pack: _pack,
      promotions: await _readPromotions(),
      taxes: await _readTaxes(),
      nowUtcMs: now,
      unitCosts: unitCosts,
    );
  }

  @override
  Future<RecordedSale> finalize(
    SaleQuote expected,
    List<PaymentInput> inputs, {
    OperationApproval? approval,
  }) async {
    _access.require(AccessAction.sell);
    final payments = PaymentEngine.settle(expected.header.total, inputs);
    return _db.transaction(() async {
      _access.require(AccessAction.sell);
      await requireCurrencyEpoch(_db, _currencyEpoch);
      final header = expected.header;
      // The draft ID is a durable idempotency key, even after restart.
      final existing = await (_db.select(
        _db.saleRecords,
      )..where((row) => row.draftId.equals(header.draftId))).getSingleOrNull();
      if (existing != null) {
        final recorded = await _details(existing);
        if (recorded.customer != null ||
            !_visibleQuote(recorded.quote).matches(expected) ||
            !sameSnapshots(recorded.payments, payments)) {
          throw const CheckoutException(CheckoutFailure.alreadyFinalized);
        }
        return _visibleSale(recorded);
      }
      if (await _pendingRow(header.storeId) != null) {
        throw const CheckoutException(CheckoutFailure.pendingCheckout);
      }
      final now = _clock.nowUtc().millisecondsSinceEpoch;
      final current = await _quote(header.storeId, now);
      if (!_visibleQuote(current).matches(expected)) {
        throw const CheckoutException(CheckoutFailure.staleQuote);
      }
      if (!await cashSessionHasCapacity(
        _db,
        header.storeId,
        current.header.total.minorUnits,
      )) {
        throw const CheckoutException(CheckoutFailure.cashSessionCapacity);
      }
      final approver = current.hasManualDiscounts
          ? _access.authorize(
              saleDiscountApproval(current, payments, creditMinor: 0),
              approval,
            )
          : null;
      return _visibleSale(
        await _writeSale(
          _ids.next(),
          now,
          current,
          payments,
          approver: approver,
        ),
      );
    });
  }

  Future<CheckoutAttemptRecord?> _pendingRow(String storeId) =>
      (_db.select(_db.checkoutAttemptRecords)..where(
            (row) => row.storeId.equals(storeId) & row.state.equals('open'),
          ))
          .getSingleOrNull();

  Future<CheckoutAttemptRecord> _attemptRow(String storeId, String id) async {
    final row =
        await (_db.select(_db.checkoutAttemptRecords)
              ..where((row) => row.storeId.equals(storeId) & row.id.equals(id)))
            .getSingleOrNull();
    if (row == null) {
      throw const CheckoutException(CheckoutFailure.checkoutNotFound);
    }
    return row;
  }

  @override
  Future<CheckoutAttempt?> pending(String storeId) async {
    _access.require(AccessAction.sell);
    final attempt = await _pendingAttempt(storeId);
    return attempt == null ? null : _visibleAttempt(attempt);
  }

  Future<CheckoutAttempt?> _pendingAttempt(String storeId) async {
    final row = await _pendingRow(storeId);
    return row == null ? null : CheckoutAttemptCodec(_db).decode(row);
  }

  @override
  Future<CheckoutAttempt> begin(
    SaleQuote expected,
    List<PaymentInput> inputs, {
    String? customerId,
    Money? credit,
    OperationApproval? approval,
  }) async {
    _access.require(AccessAction.sell);
    if (customerId == null && credit != null) {
      throw const FormatException('Credit requires a customer');
    }
    final debt = credit ?? Money(0, expected.header.currency);
    final payments = PaymentEngine.settle(
      payableTotal(expected.header.total, debt),
      inputs,
    );
    return _db.transaction(() async {
      _access.require(AccessAction.sell);
      await requireCurrencyEpoch(_db, _currencyEpoch);
      final storeId = expected.header.storeId;
      final existing = await _pendingAttempt(storeId);
      if (existing != null) {
        if (_visibleQuote(existing.quote).matches(expected) &&
            existing.customer?.id == customerId &&
            (existing.customer?.credit ?? Money(0, expected.header.currency)) ==
                debt &&
            sameSnapshots(existing.payments, payments)) {
          return _visibleAttempt(existing);
        }
        throw const CheckoutException(CheckoutFailure.pendingCheckout);
      }
      final now = _clock.nowUtc().millisecondsSinceEpoch;
      final current = await _quote(storeId, now);
      if (!_visibleQuote(current).matches(expected)) {
        throw const CheckoutException(CheckoutFailure.staleQuote);
      }
      if (!await cashSessionHasCapacity(
        _db,
        storeId,
        current.header.total.minorUnits,
      )) {
        throw const CheckoutException(CheckoutFailure.cashSessionCapacity);
      }
      final customer = customerId == null
          ? null
          : await _customerSnapshot(storeId, customerId, debt);
      final attempt = CheckoutAttempt(
        id: _ids.next(),
        createdAtUtcMs: now,
        quote: current,
        payments: payments,
        confirmedCount: 0,
        customer: customer,
      );
      _access.require(AccessAction.sell);
      final approver = current.hasManualDiscounts
          ? _access.authorize(
              saleDiscountApproval(
                current,
                payments,
                customerId: customerId,
                creditMinor: debt.minorUnits,
              ),
              approval,
            )
          : null;
      final actor = _access.captureActor(AccessAction.sell);
      await _changeStock(current, now, _StockOperation.reserve);
      await _insertAttempt(attempt);
      await recordCommercialEvent(
        _db,
        kind: 'checkout_started',
        resourceId: attempt.id,
        actor: actor?.snapshot,
        approver: approver?.snapshot,
        occurredAt: now,
      );
      return _visibleAttempt(attempt);
    });
  }

  Future<CustomerRecord> _activeCustomer(String storeId, String id) async {
    final row =
        await (_db.select(_db.customerRecords)..where(
              (t) =>
                  t.id.equals(id) &
                  t.storeId.equals(storeId) &
                  t.archivedAt.isNull(),
            ))
            .getSingleOrNull();
    if (row == null) throw StateError('Customer unavailable');
    return row;
  }

  Future<SaleCustomer> _customerSnapshot(
    String storeId,
    String id,
    Money credit,
  ) async {
    final row = await _activeCustomer(storeId, id);
    final currency = Currency(row.currencyCode, row.fractionDigits);
    if (currency != credit.currency) {
      throw StateError('Customer currency mismatch');
    }
    // Check overflow before any money is received; the open attempt locks the account.
    if (credit.minorUnits > 0) {
      CustomerBalancePolicy.apply(
        Money(row.balanceMinor, currency),
        credit,
        AccountEntryKind.debt,
      );
    }
    return (id: row.id, name: row.name, credit: credit);
  }

  Future<void> _postSaleDebt(
    String saleId,
    SaleQuoteHeader header,
    SaleCustomer customer,
    int now,
  ) async {
    final row = await _activeCustomer(header.storeId, customer.id);
    final balance = Money(
      row.balanceMinor,
      Currency(row.currencyCode, row.fractionDigits),
    );
    final next = CustomerBalancePolicy.apply(
      balance,
      customer.credit,
      AccountEntryKind.debt,
    );
    final count =
        await (_db.update(_db.customerRecords)..where(
              (t) =>
                  t.id.equals(row.id) &
                  t.storeId.equals(header.storeId) &
                  t.rowVersion.equals(row.rowVersion),
            ))
            .write(
              CustomerRecordsCompanion(
                balanceMinor: Value(next.minorUnits),
                rowVersion: Value(row.rowVersion + 1),
                updatedAt: Value(now),
              ),
            );
    if (count != 1) throw StateError('Customer changed');
    await _db
        .into(_db.customerAccountEntries)
        .insert(
          CustomerAccountEntriesCompanion.insert(
            id: _ids.next(),
            customerId: row.id,
            saleId: Value(saleId),
            kind: AccountEntryKind.debt.name,
            amountMinor: customer.credit.minorUnits,
            balanceAfterMinor: next.minorUnits,
            sequence: row.rowVersion + 1,
            deviceId: header.deviceId,
            createdAt: now,
          ),
        );
  }

  Future<void> _insertAttempt(CheckoutAttempt attempt) async {
    await _db
        .into(_db.checkoutAttemptRecords)
        .insert(
          CheckoutAttemptRecordsCompanion.insert(
            id: attempt.id,
            storeId: attempt.quote.header.storeId,
            draftId: attempt.quote.header.draftId,
            replacesId: Value(attempt.replacesId),
            state: 'open',
            customerId: Value(attempt.customer?.id),
            customerName: Value(attempt.customer?.name),
            creditMinor: Value(attempt.customer?.credit.minorUnits),
            payload: CheckoutAttemptCodec(_db).encode(attempt),
            confirmedCount: attempt.confirmedCount,
            createdAt: attempt.createdAtUtcMs,
            updatedAt: attempt.createdAtUtcMs,
          ),
        );
  }

  @override
  Future<CheckoutAttempt> replaceRemaining(
    String storeId,
    String attemptId,
    int expectedConfirmedCount,
    List<PaymentInput> remaining,
  ) => _db.transaction(() async {
    _access.require(AccessAction.sell);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    final row = await _attemptRow(storeId, attemptId);
    final previous = CheckoutAttemptCodec(_db).decode(row);
    if (expectedConfirmedCount != previous.confirmedCount ||
        expectedConfirmedCount <= 0 ||
        previous.isFullyConfirmed) {
      throw const CheckoutException(CheckoutFailure.invalidCheckoutProgress);
    }
    final combined = PaymentEngine.settle(previous.payable, [
      for (final payment in previous.payments.take(expectedConfirmedCount))
        PaymentInput(
          kind: payment.kind,
          applied: payment.applied,
          received: payment.received,
          reference: payment.reference,
        ),
      ...remaining,
    ]);
    if (row.state == 'superseded') {
      final replacement = await _pendingAttempt(storeId);
      if (replacement != null &&
          replacement.replacesId == row.id &&
          sameSnapshots(replacement.payments, combined)) {
        return _visibleAttempt(replacement);
      }
    }
    if (row.state != 'open') {
      throw const CheckoutException(CheckoutFailure.invalidCheckoutProgress);
    }
    final replacement = CheckoutAttempt(
      id: _ids.next(),
      createdAtUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
      quote: previous.quote,
      payments: combined,
      confirmedCount: expectedConfirmedCount,
      replacesId: previous.id,
      customer: previous.customer,
    );
    // Release and reacquire the lock inside the same transaction. Retain the
    // superseded plan for audit; no received payment can be modified.
    await _updateAttempt(
      row,
      confirmedCount: row.confirmedCount,
      state: 'superseded',
    );
    _access.require(AccessAction.sell);
    final actor = _access.captureActor(AccessAction.sell);
    await _insertAttempt(replacement);
    await recordCommercialEvent(
      _db,
      kind: 'checkout_replaced',
      resourceId: replacement.id,
      actor: actor?.snapshot,
      occurredAt: replacement.createdAtUtcMs,
    );
    return _visibleAttempt(replacement);
  });

  @override
  Future<CheckoutAttempt> confirmPayment(
    String storeId,
    String attemptId,
    int position,
  ) => _db.transaction(() async {
    _access.require(AccessAction.sell);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    final row = await _attemptRow(storeId, attemptId);
    final attempt = CheckoutAttemptCodec(_db).decode(row);
    if (row.state != 'open' ||
        position < 0 ||
        position >= attempt.payments.length ||
        position > row.confirmedCount) {
      throw const CheckoutException(CheckoutFailure.invalidCheckoutProgress);
    }
    if (position < row.confirmedCount) return _visibleAttempt(attempt);
    _access.require(AccessAction.sell);
    final actor = _access.captureActor(AccessAction.sell);
    await _updateAttempt(row, confirmedCount: position + 1, state: 'open');
    await recordCommercialEvent(
      _db,
      kind: 'payment_confirmed',
      resourceId: '$attemptId:$position',
      actor: actor?.snapshot,
      occurredAt: _clock.nowUtc().millisecondsSinceEpoch,
    );
    return _visibleAttempt(
      CheckoutAttemptCodec(_db).decode(await _attemptRow(storeId, attemptId)),
    );
  });

  @override
  Future<void> abandonUnpaid(String storeId, String attemptId) =>
      _db.transaction(() async {
        _access.require(AccessAction.sell);
        await requireCurrencyEpoch(_db, _currencyEpoch);
        final row = await _attemptRow(storeId, attemptId);
        if (row.state == 'abandoned') return;
        final attempt = CheckoutAttemptCodec(_db).decode(row);
        if (row.state != 'open' || row.confirmedCount != 0) {
          throw const CheckoutException(
            CheckoutFailure.invalidCheckoutProgress,
          );
        }
        _access.require(AccessAction.sell);
        final actor = _access.captureActor(AccessAction.sell);
        final now = _clock.nowUtc().millisecondsSinceEpoch;
        await _changeStock(attempt.quote, now, _StockOperation.release);
        await _updateAttempt(row, confirmedCount: 0, state: 'abandoned');
        await recordCommercialEvent(
          _db,
          kind: 'checkout_abandoned',
          resourceId: attemptId,
          actor: actor?.snapshot,
          occurredAt: now,
        );
      });

  @override
  Future<RecordedSale> complete(
    String storeId,
    String attemptId,
  ) => _db.transaction(() async {
    _access.require(AccessAction.sell);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    final row = await _attemptRow(storeId, attemptId);
    final attempt = CheckoutAttemptCodec(_db).decode(row);
    if (row.state == 'completed') {
      final existing =
          await (_db.select(_db.saleRecords)..where(
                (row) => row.storeId.equals(storeId) & row.id.equals(attemptId),
              ))
              .getSingleOrNull();
      final sale = existing == null ? null : await _details(existing);
      if (sale == null ||
          !sale.quote.matches(attempt.quote) ||
          sale.customer != attempt.customer ||
          !sameSnapshots(sale.payments, attempt.payments)) {
        throw const FormatException('Completed checkout does not reconcile');
      }
      return _visibleSale(sale);
    }
    if (row.state != 'open' || !attempt.isFullyConfirmed) {
      throw const CheckoutException(CheckoutFailure.invalidCheckoutProgress);
    }
    // Never reprice after the merchant receives money. The open attempt
    // locks the draft, and the exact original version is consumed below.
    await _updateAttempt(
      row,
      confirmedCount: row.confirmedCount,
      state: 'completed',
    );
    return _visibleSale(
      await _writeSale(
        attempt.id,
        _clock.nowUtc().millisecondsSinceEpoch,
        attempt.quote,
        attempt.payments,
        reserved: true,
        customer: attempt.customer,
      ),
    );
  });

  Future<void> _updateAttempt(
    CheckoutAttemptRecord row, {
    required int confirmedCount,
    required String state,
  }) async {
    final count =
        await (_db.update(_db.checkoutAttemptRecords)..where(
              (value) =>
                  value.id.equals(row.id) &
                  value.storeId.equals(row.storeId) &
                  value.state.equals(row.state) &
                  value.confirmedCount.equals(row.confirmedCount),
            ))
            .write(
              CheckoutAttemptRecordsCompanion(
                state: Value(state),
                confirmedCount: Value(confirmedCount),
                updatedAt: Value(_clock.nowUtc().millisecondsSinceEpoch),
              ),
            );
    if (count != 1) {
      throw const CheckoutException(CheckoutFailure.invalidCheckoutProgress);
    }
  }

  /// All changes run inside the caller's sale/checkout transaction. A
  /// replacement keeps the same reservation; retries return existing records.
  Future<void> _changeStock(
    SaleQuote quote,
    int now,
    _StockOperation operation, {
    String? saleId,
  }) async {
    final deducting =
        operation == _StockOperation.sell ||
        operation == _StockOperation.consumeReservation;
    if (deducting != (saleId != null)) {
      throw StateError('Stock deduction requires a sale identifier');
    }
    for (final line in quote.lines) {
      final quantity = line.quantity;
      final changes = switch (operation) {
        _StockOperation.reserve => 'reserved_steps = reserved_steps + ?',
        _StockOperation.release => 'reserved_steps = reserved_steps - ?',
        _StockOperation.consumeReservation =>
          'stock_steps = stock_steps - ?, reserved_steps = reserved_steps - ?',
        _StockOperation.sell => 'stock_steps = stock_steps - ?',
      };
      final condition = switch (operation) {
        _StockOperation.reserve || _StockOperation.sell => 'deleted_at IS NULL AND is_active = 1 AND stock_steps - reserved_steps >= ?',
        _StockOperation.release ||
        _StockOperation.consumeReservation => 'reserved_steps >= ?',
      };
      if (saleId != null) {
        // The sale header already exists in this transaction. Record the
        // physical balance before changing it; the stock trigger recognizes
        // this exact revision and does not append a duplicate adjustment.
        await _db.customStatement(
          'INSERT INTO inventory_movements '
          '(product_id, product_name, unit_code, previous_steps, resulting_steps, '
          'kind, recorded_at, device_id, product_version, sale_id) '
          "SELECT id, name, unit_code, stock_steps, stock_steps - ?, 'sale', "
          '?, ?, row_version + 1, ? FROM catalog_products '
          'WHERE id = ? AND unit_code = ? AND $condition',
          [
            quantity,
            now,
            quote.header.deviceId,
            saleId,
            line.productId,
            line.unit.code,
            quantity,
          ],
        );
      }
      final changed = await _db.customUpdate(
        'UPDATE catalog_products SET $changes, row_version = row_version + 1, '
        'updated_at = ?, device_id = ? WHERE id = ? AND unit_code = ? AND $condition',
        variables: [
          Variable.withInt(quantity),
          if (operation == _StockOperation.consumeReservation)
            Variable.withInt(quantity),
          Variable.withInt(now),
          Variable.withString(quote.header.deviceId),
          Variable.withString(line.productId),
          Variable.withString(line.unit.code),
          Variable.withInt(quantity),
        ],
        updates: {_db.catalogProducts},
      );
      if (changed != 1) {
        throw const CheckoutException(CheckoutFailure.insufficientStock);
      }
    }
  }

  // Both the legacy one-shot contract and the recovery workflow share the
  // same writer. Callers must already be inside the database transaction.
  Future<RecordedSale> _writeSale(
    String id,
    int now,
    SaleQuote current,
    List<RecordedPayment> payments, {
    bool reserved = false,
    SaleCustomer? customer,
    OperatorProfile? approver,
  }) async {
    _access.require(AccessAction.sell);
    final actor = _access.captureActor(AccessAction.sell);
    final header = current.header;
    await _db
        .into(_db.saleRecords)
        .insert(
          SaleRecordMapper.header(id, now, header).copyWith(
            customerId: Value(customer?.id),
            customerName: Value(customer?.name),
            creditMinor: Value(customer?.credit.minorUnits),
          ),
        );
    await _changeStock(
      current,
      now,
      reserved ? _StockOperation.consumeReservation : _StockOperation.sell,
      saleId: id,
    );
    if (customer != null && customer.credit.minorUnits > 0) {
      await _postSaleDebt(id, header, customer, now);
    }
    await _db.batch((batch) {
      batch.insertAll(_db.saleLineRecords, [
        for (var index = 0; index < current.lines.length; index++)
          SaleRecordMapper.line(id, index, current.lines[index]),
      ]);
      if (payments.isNotEmpty) {
        batch.insertAll(_db.salePaymentRecords, [
          for (var index = 0; index < payments.length; index++)
            SaleRecordMapper.payment(id, index, payments[index]),
        ]);
      }
    });
    final removed =
        await (_db.delete(_db.savedDraftRecords)..where(
              (row) =>
                  row.id.equals(header.draftId) &
                  row.storeId.equals(header.storeId) &
                  row.state.equals('active') &
                  row.rowVersion.equals(header.draftVersion),
            ))
            .go();
    if (removed != 1) {
      throw const CheckoutException(CheckoutFailure.staleQuote);
    }
    await recordCommercialEvent(
      _db,
      kind: 'sale_completed',
      resourceId: id,
      actor: actor?.snapshot,
      approver: approver?.snapshot,
      occurredAt: now,
    );
    return RecordedSale(
      id: id,
      finalizedAtUtcMs: now,
      quote: current,
      payments: payments,
      customer: customer,
      recordedBy: actor?.name,
    );
  }

  @override
  Future<RecordedSale?> find(String storeId, String saleId) =>
      _db.transaction(() async {
        _access.require(AccessAction.readOperationalSales);
        final row =
            await (_db.select(_db.saleRecords)..where(
                  (row) => row.storeId.equals(storeId) & row.id.equals(saleId),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        return _visibleSale(await _details(row));
      });

  @override
  Future<RecordedSale?> findByDraft(String storeId, String draftId) =>
      _db.transaction(() async {
        _access.require(AccessAction.readOperationalSales);
        final row =
            await (_db.select(_db.saleRecords)..where(
                  (row) =>
                      row.storeId.equals(storeId) & row.draftId.equals(draftId),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        return _visibleSale(await _details(row));
      });

  Future<RecordedSale> _details(SaleRecord row) async {
    final header = SaleRecordMapper.readHeader(row);
    final lines =
        await (_db.select(_db.saleLineRecords)
              ..where((line) => line.saleId.equals(row.id))
              ..orderBy([(line) => OrderingTerm.asc(line.position)]))
            .get();
    final payments =
        await (_db.select(_db.salePaymentRecords)
              ..where((payment) => payment.saleId.equals(row.id))
              ..orderBy([(payment) => OrderingTerm.asc(payment.position)]))
            .get();
    final audit = await _db
        .customSelect(
          "SELECT operator_name FROM commercial_audit_events WHERE event_kind='sale_completed' AND resource_id=?",
          variables: [Variable.withString(row.id)],
        )
        .getSingleOrNull();
    return RecordedSale(
      recordedBy: audit?.read<String>('operator_name'),
      id: row.id,
      finalizedAtUtcMs: row.finalizedAt,
      customer: row.customerId == null
          ? null
          : (
              id: row.customerId!,
              name: row.customerName!,
              credit: Money(row.creditMinor!, header.currency),
            ),
      quote: SaleQuote(
        header: header,
        lines: lines.map(
          (line) => SaleRecordMapper.readLine(line, header.currency),
        ),
      ),
      payments: payments.map(
        (payment) => SaleRecordMapper.readPayment(payment, header.currency),
      ),
    );
  }

  @override
  Future<List<SaleHistoryEntry>> history(
    String storeId, {
    String? customerId,
    SaleHistoryFilter filter = const SaleHistoryFilter(),
    SaleHistoryCursor? before,
    int limit = 50,
  }) => _db.transaction(() async {
    _access.require(AccessAction.readOperationalSales);
    if (limit < 1 || limit > 100) {
      throw const CheckoutException(CheckoutFailure.invalidPage);
    }
    final from = filter.fromUtcMs;
    final until = filter.untilUtcMs;
    if (from != null && until != null && from >= until) {
      throw const CheckoutException(CheckoutFailure.invalidPage);
    }
    if (!filter.hasValidPrefix) return const [];
    final prefix = filter.normalizedPrefix;
    final query = _db.select(_db.saleRecords)
      ..where((row) {
        var scope = customerId == null
            ? row.storeId.equals(storeId)
            : row.storeId.equals(storeId) & row.customerId.equals(customerId);
        if (prefix.isNotEmpty) {
          scope =
              scope &
              (prefix.length == 36
                  ? row.id.equals(prefix)
                  : row.id.like('$prefix%'));
        }
        if (from != null) {
          scope = scope & row.finalizedAt.isBiggerOrEqualValue(from);
        }
        if (until != null) {
          scope = scope & row.finalizedAt.isSmallerThanValue(until);
        }
        if (before == null) return scope;
        return scope &
            (row.finalizedAt.isSmallerThanValue(before.finalizedAtUtcMs) |
                (row.finalizedAt.equals(before.finalizedAtUtcMs) &
                    row.id.isSmallerThanValue(before.id)));
      })
      ..orderBy([
        (row) => OrderingTerm.desc(row.finalizedAt),
        (row) => OrderingTerm.desc(row.id),
      ])
      ..limit(limit);
    final rows = await query.get();
    final returns = <String, QueryRow>{};
    if (rows.isNotEmpty) {
      final marks = List.filled(rows.length, '?').join(',');
      final summaries = await _db
          .customSelect(
            '''
SELECT r.sale_id, SUM(r.total_minor) AS refunded, MAX(r.kind='cancellation') AS cancelled,
 NOT EXISTS (SELECT 1 FROM sale_line_records o WHERE o.sale_id=r.sale_id AND o.quantity>(SELECT COALESCE(SUM(l.quantity),0) FROM sale_return_lines l WHERE l.sale_id=o.sale_id AND l.position=o.position)) AS complete
FROM sale_returns r WHERE r.sale_id IN ($marks) GROUP BY r.sale_id
''',
            variables: [for (final row in rows) Variable.withString(row.id)],
          )
          .get();
      for (final summary in summaries) {
        returns[summary.read<String>('sale_id')] = summary;
      }
    }
    return List<SaleHistoryEntry>.unmodifiable([
      for (final row in rows)
        (
          id: row.id,
          storeId: row.storeId,
          finalizedAtUtcMs: row.finalizedAt,
          total: Money(row.totalMinor, SaleRecordMapper.currency(row)),
          customerName: row.customerName,
          credit: Money(row.creditMinor ?? 0, SaleRecordMapper.currency(row)),
          refunded: Money(
            returns[row.id]?.read<int>('refunded') ?? 0,
            SaleRecordMapper.currency(row),
          ),
          hasReturns: returns.containsKey(row.id),
          fullyReturned: returns[row.id]?.read<int>('complete') == 1,
          cancelled: returns[row.id]?.read<int>('cancelled') == 1,
        ),
    ]);
  });
}

enum _StockOperation { reserve, release, consumeReservation, sell }
