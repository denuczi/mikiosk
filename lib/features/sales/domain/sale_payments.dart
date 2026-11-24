import '../../../core/domain/money.dart';

/// Stable accounting categories, independent of localized display names.
/// Custom payment-method definitions can later map to these categories.
enum PaymentKind {
  cash,
  debitCard,
  creditCard,
  bankTransfer,
  digitalWallet,
  other,
}

enum PaymentFailure {
  invalidTotal,
  invalidAmount,
  currencyMismatch,
  invalidChange,
  invalidReference,
  tooManyPayments,
  multipleCashPayments,
  outstandingBalance,
  excessivePayment,
}

final class PaymentException implements Exception {
  const PaymentException(this.reason);
  final PaymentFailure reason;
}

/// Applied money settles the sale; tendered money is what was received.
/// External payments are recorded, never authorized or captured by Mikiosk.
final class PaymentInput {
  const PaymentInput({
    required this.kind,
    required this.applied,
    this.received,
    this.reference,
  });

  final PaymentKind kind;
  final Money applied;
  final Money? received;
  final String? reference;
}

typedef RecordedPayment = ({
  PaymentKind kind,
  Money applied,
  Money received,
  Money change,
  String? reference,
});

/// Exact settlement policy for one currency. Only cash can return change.
/// No implicit credit, exchange rates, card surcharges or rounding are applied.
abstract final class PaymentEngine {
  static const maxPayments = 32;

  static List<RecordedPayment> settle(Money total, List<PaymentInput> inputs) {
    if (total.minorUnits < 0) {
      throw const PaymentException(PaymentFailure.invalidTotal);
    }
    if (inputs.length > maxPayments) {
      throw const PaymentException(PaymentFailure.tooManyPayments);
    }
    var remaining = total;
    var cashSeen = false;
    final payments = <RecordedPayment>[];
    for (final input in inputs) {
      final applied = input.applied;
      final received = input.received ?? applied;
      if (applied.currency != total.currency ||
          received.currency != total.currency) {
        throw const PaymentException(PaymentFailure.currencyMismatch);
      }
      if (applied.minorUnits <= 0 || received.minorUnits < applied.minorUnits) {
        throw const PaymentException(PaymentFailure.invalidAmount);
      }
      if (applied.minorUnits > remaining.minorUnits) {
        throw const PaymentException(PaymentFailure.excessivePayment);
      }
      if (input.kind == PaymentKind.cash) {
        if (cashSeen) {
          throw const PaymentException(PaymentFailure.multipleCashPayments);
        }
        cashSeen = true;
      } else if (received != applied) {
        throw const PaymentException(PaymentFailure.invalidChange);
      }
      final reference = input.reference?.trim();
      if (reference != null &&
          (reference.length > 120 ||
              RegExp(r'[\x00-\x1f\x7f]').hasMatch(reference))) {
        throw const PaymentException(PaymentFailure.invalidReference);
      }
      payments.add((
        kind: input.kind,
        applied: applied,
        received: received,
        change: received - applied,
        reference: reference == null || reference.isEmpty ? null : reference,
      ));
      remaining = remaining - applied;
    }
    if (remaining.minorUnits != 0) {
      throw const PaymentException(PaymentFailure.outstandingBalance);
    }
    return List.unmodifiable(payments);
  }
}
