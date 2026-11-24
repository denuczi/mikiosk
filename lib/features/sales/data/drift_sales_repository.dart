import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../regional/domain/country_pack.dart';
import '../../settings/domain/store_configuration_repository.dart';
import '../../taxes/domain/tax_rule.dart';
import '../domain/sale_payments.dart';
import '../domain/sale_quote.dart';
import '../domain/sales_repository.dart';
import 'drift_draft_repository.dart';
import 'sale_record_mapper.dart';

/// All readers injected here must use the same AppDatabase instance, so the
/// quote is rebuilt inside the transaction against the authoritative records.
final class DriftSalesRepository implements SalesRepository {
  const DriftSalesRepository({
    required AppDatabase database,
    required this._pack,
    required this._stores,
    required this._readPromotions,
    required this._readTaxes,
    required this._clock,
    required this._ids,
  }) : _db = database;

  final AppDatabase _db;
  final CountryPack _pack;
  final StoreConfigurationRepository _stores;
  final Future<List<PromotionRule>> Function() _readPromotions;
  final Future<List<TaxRule>> Function() _readTaxes;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  Future<SaleQuote> prepare(String storeId) => _db.transaction(
    () => _quote(storeId, _clock.nowUtc().millisecondsSinceEpoch),
  );

  Future<SaleQuote> _quote(String storeId, int now) async {
    final store = await _stores.load();
    if (store == null || store.id != storeId) {
      throw const CheckoutException(CheckoutFailure.storeMismatch);
    }
    final draft = await DriftDraftRepository(_db)
        .loadActive(storeId, _pack.currency);
    if (draft == null || draft.cart.isEmpty) {
      throw const CheckoutException(CheckoutFailure.noActiveDraft);
    }
    // Archived/disabled products cannot be sold. A price change does not
    // invalidate the draft's captured price, but a selling-unit change does.
    final ids = draft.cart.lines.keys.toList(growable: false);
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
    }
    return SaleQuoteEngine.quote(
      draft: draft,
      store: store,
      pack: _pack,
      promotions: await _readPromotions(),
      taxes: await _readTaxes(),
      nowUtcMs: now,
    );
  }

  @override
  Future<RecordedSale> finalize(
    SaleQuote expected,
    List<PaymentInput> inputs,
  ) async {
    final payments = PaymentEngine.settle(expected.header.total, inputs);
    return _db.transaction(() async {
      final header = expected.header;
      // The draft ID is a durable idempotency key, even after restart.
      final existing = await (_db.select(
        _db.saleRecords,
      )..where((row) => row.draftId.equals(header.draftId))).getSingleOrNull();
      if (existing != null) {
        final recorded = await _details(existing);
        if (!recorded.quote.matches(expected) ||
            !sameSnapshots(recorded.payments, payments)) {
          throw const CheckoutException(CheckoutFailure.alreadyFinalized);
        }
        return recorded;
      }
      final now = _clock.nowUtc().millisecondsSinceEpoch;
      final current = await _quote(header.storeId, now);
      if (!current.matches(expected)) {
        throw const CheckoutException(CheckoutFailure.staleQuote);
      }
      final id = _ids.next();
      await _db
          .into(_db.saleRecords)
          .insert(SaleRecordMapper.header(id, now, current.header));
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
      return RecordedSale(
        id: id,
        finalizedAtUtcMs: now,
        quote: current,
        payments: payments,
      );
    });
  }

  @override
  Future<RecordedSale?> find(String storeId, String saleId) =>
      _db.transaction(() async {
        final row =
            await (_db.select(_db.saleRecords)..where(
                  (row) => row.storeId.equals(storeId) & row.id.equals(saleId),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        return _details(row);
      });

  @override
  Future<RecordedSale?> findByDraft(String storeId, String draftId) =>
      _db.transaction(() async {
        final row =
            await (_db.select(_db.saleRecords)..where(
                  (row) =>
                      row.storeId.equals(storeId) & row.draftId.equals(draftId),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        return _details(row);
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
    return RecordedSale(
      id: row.id,
      finalizedAtUtcMs: row.finalizedAt,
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
    SaleHistoryCursor? before,
    int limit = 50,
  }) async {
    if (limit < 1 || limit > 100) {
      throw const CheckoutException(CheckoutFailure.invalidPage);
    }
    final query = _db.select(_db.saleRecords)
      ..where((row) {
        final scope = row.storeId.equals(storeId);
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
    return List.unmodifiable([
      for (final row in rows)
        (
          id: row.id,
          storeId: row.storeId,
          finalizedAtUtcMs: row.finalizedAt,
          total: Money(row.totalMinor, SaleRecordMapper.currency(row)),
        ),
    ]);
  }
}
