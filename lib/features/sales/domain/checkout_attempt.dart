import '../../access/domain/commercial_access.dart';

import '../../../core/domain/money.dart';
import 'sale_customer.dart';
import 'sale_payments.dart';
import 'sale_quote.dart';
import 'sales_repository.dart';

/// A frozen payment plan. Confirmation means the operator has checked the
/// external payment (and, for cash, delivered any change). An unconfirmed
/// payment is uncertain after interruption, not proof of non-payment.
final class CheckoutAttempt {
  CheckoutAttempt({
    required this.id,
    required this.createdAtUtcMs,
    required this.quote,
    required Iterable<RecordedPayment> payments,
    required this.confirmedCount,
    this.replacesId,
    this.customer,
  }) : payments = List.unmodifiable(payments) {
    if (confirmedCount < 0 || confirmedCount > this.payments.length) {
      throw const FormatException('Invalid checkout progress');
    }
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
      throw const FormatException('Invalid checkout payment snapshot');
    }
  }

  final String id;
  final int createdAtUtcMs;
  final SaleQuote quote;
  final List<RecordedPayment> payments;
  final int confirmedCount;
  final String? replacesId;
  final SaleCustomer? customer;

  Money get payable => payableTotal(quote.header.total, customer?.credit);

  bool get isFullyConfirmed => confirmedCount == payments.length;
}

/// Operator-driven recovery, with no bank or terminal side effects.
abstract interface class CheckoutRepository {
  Future<CheckoutAttempt?> pending(String storeId);

  /// Persist before receiving money or initiating an external payment.
  Future<CheckoutAttempt> begin(
    SaleQuote expected,
    List<PaymentInput> inputs, {
    String? customerId,
    Money? credit,
    OperationApproval? approval,
  });

  /// Mark exactly the next planned payment as received; replay is harmless.
  Future<CheckoutAttempt> confirmPayment(
    String storeId,
    String attemptId,
    int position,
  );

  /// Only after explicitly checking that NO money was received. An uncertain
  /// or partially received payment must be reconciled, not silently abandoned.
  Future<void> abandonUnpaid(String storeId, String attemptId);

  /// Replace only the unconfirmed suffix, after checking that NONE of those
  /// payments were received. Retain the original plan and confirmed prefix.
  Future<CheckoutAttempt> replaceRemaining(
    String storeId,
    String attemptId,
    int expectedConfirmedCount,
    List<PaymentInput> remaining,
  );

  /// Consume the locked draft and write the frozen sale in one transaction.
  Future<RecordedSale> complete(String storeId, String attemptId);
}
