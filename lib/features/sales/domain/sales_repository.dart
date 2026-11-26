import '../../access/domain/commercial_access.dart';

import '../../../core/domain/money.dart';
import 'sale_payments.dart';
import 'sale_customer.dart';
import 'sale_quote.dart';
import 'sale_history_filter.dart';

/// Stable keyset cursor; history never loads the entire sales ledger.
typedef SaleHistoryCursor = ({int finalizedAtUtcMs, String id});

typedef SaleHistoryEntry = ({
  String id,
  String storeId,
  int finalizedAtUtcMs,
  Money total,
  String? customerName,
  Money credit,
  Money refunded,
  bool hasReturns,
  bool fullyReturned,
  bool cancelled,
});

final class RecordedSale {
  RecordedSale({
    required this.id,
    required this.finalizedAtUtcMs,
    required this.quote,
    required Iterable<RecordedPayment> payments,
    this.customer,
    this.recordedBy,
  }) : payments = List.unmodifiable(payments) {
    final checked = PaymentEngine.settle(
      payableTotal(quote.header.total, customer?.credit),
      [
        for (final payment in this.payments)
          PaymentInput(
            kind: payment.kind,
            applied: payment.applied,
            received: payment.received,
            reference: payment.reference,
          ),
      ],
    );
    if (!sameSnapshots(checked, this.payments)) {
      throw const FormatException('Recorded payments do not reconcile');
    }
  }

  final String id;
  final int finalizedAtUtcMs;
  final SaleQuote quote;
  final List<RecordedPayment> payments;
  final SaleCustomer? customer;

  /// Historical snapshot; absent for sales without authenticated attribution.
  final String? recordedBy;
}

abstract interface class SalesRepository {
  Future<SaleQuote> prepare(String storeId);

  /// The same consumed draft and identical confirmation return the same sale.
  /// A changed quote or payment must never silently settle a different sale.
  Future<RecordedSale> finalize(
    SaleQuote expected,
    List<PaymentInput> inputs, {
    OperationApproval? approval,
  });

  Future<RecordedSale?> find(String storeId, String saleId);

  /// Recover an already committed sale even when the original draft is gone.
  Future<RecordedSale?> findByDraft(String storeId, String draftId);

  Future<List<SaleHistoryEntry>> history(
    String storeId, {
    String? customerId,
    SaleHistoryFilter filter = const SaleHistoryFilter(),
    SaleHistoryCursor? before,
    int limit = 50,
  });
}
