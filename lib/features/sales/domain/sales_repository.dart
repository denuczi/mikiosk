import '../../../core/domain/money.dart';
import 'sale_payments.dart';
import 'sale_quote.dart';

/// Stable keyset cursor; history never loads the entire sales ledger.
typedef SaleHistoryCursor = ({int finalizedAtUtcMs, String id});

typedef SaleHistoryEntry = ({
  String id,
  String storeId,
  int finalizedAtUtcMs,
  Money total,
});

final class RecordedSale {
  RecordedSale({
    required this.id,
    required this.finalizedAtUtcMs,
    required this.quote,
    required Iterable<RecordedPayment> payments,
  }) : payments = List.unmodifiable(payments) {
    final checked = PaymentEngine.settle(quote.header.total, [
      for (final payment in this.payments)
        PaymentInput(
          kind: payment.kind,
          applied: payment.applied,
          received: payment.received,
          reference: payment.reference,
        ),
    ]);
    if (!sameSnapshots(checked, this.payments)) {
      throw const FormatException('Recorded payments do not reconcile');
    }
  }

  final String id;
  final int finalizedAtUtcMs;
  final SaleQuote quote;
  final List<RecordedPayment> payments;
}

abstract interface class SalesRepository {
  Future<SaleQuote> prepare(String storeId);

  /// The same consumed draft and identical confirmation return the same sale.
  /// A changed quote or payment must never silently settle a different sale.
  Future<RecordedSale> finalize(SaleQuote expected, List<PaymentInput> inputs);

  Future<RecordedSale?> find(String storeId, String saleId);

  /// Recover an already committed sale even when the original draft is gone.
  Future<RecordedSale?> findByDraft(String storeId, String draftId);

  Future<List<SaleHistoryEntry>> history(
    String storeId, {
    SaleHistoryCursor? before,
    int limit = 50,
  });
}
