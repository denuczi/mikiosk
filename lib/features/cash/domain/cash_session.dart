import '../../access/domain/access_policy.dart';
import '../../access/domain/commercial_access.dart';

import '../../../core/domain/money.dart';
import '../../sales/domain/sale_payments.dart';

enum CashMovementKind { deposit, withdrawal }

enum CashFailure {
  stale,
  pendingCheckout,
  invalidAmount,
  invalidReason,
  insufficientCash,
}

final class CashException implements Exception {
  const CashException(this.reason);
  final CashFailure reason;
}

final class CashSession {
  const CashSession({
    required this.id,
    required this.openedAt,
    required this.opening,
    required this.cashSales,
    required this.nonCashSales,
    required this.creditSales,
    required this.deposits,
    required this.withdrawals,
    required this.saleCount,
    required this.movementCount,
    this.closedAt,
    this.counted,
    this.closingNote,
  });
  final int id;
  final int openedAt;
  final Money opening,
      cashSales,
      nonCashSales,
      creditSales,
      deposits,
      withdrawals;
  final int saleCount, movementCount;
  final int? closedAt;
  final Money? counted;
  final String? closingNote;
  Currency get currency => opening.currency;
  bool get isOpen => closedAt == null;
  Money get expected => opening + cashSales + deposits - withdrawals;
  Money? get difference => counted == null ? null : counted! - expected;
}

final class CashMovement {
  const CashMovement(
    this.id,
    this.kind,
    this.amount,
    this.reason,
    this.recordedAt, {
    this.expenseSequence,
    this.saleReturnId,
  });
  final int id;
  final CashMovementKind kind;
  final Money amount;
  final String reason;
  final int recordedAt;
  final int? expenseSequence;
  final String? saleReturnId;
}

final class CashSale {
  const CashSale(this.id, this.finalizedAt, this.total, this.credit);
  final String id;
  final int finalizedAt;
  final Money total;
  final Money credit;
}

abstract interface class CashRepository {
  /// Queries return at most pageSize visible records plus one lookahead.
  static const pageSize = 30;
  Future<bool> hasPendingCheckout();
  Future<Map<PaymentKind, Money>> paymentBreakdown(CashSession session);
  Future<List<CashSale>> sales(CashSession session, {String? beforeId});
  Future<CashSession?> current();
  Future<List<CashSession>> history({int? beforeId});
  Future<List<CashMovement>> movements(CashSession session, {int? beforeId});
  Future<void> open(Money opening);
  Future<void> move(
    CashSession session,
    CashMovementKind kind,
    Money amount,
    String reason, {
    OperationApproval? approval,
  });
  Future<void> close(CashSession session, Money counted, String note);
}

ApprovalRequest cashMovementApproval(
  CashSession session,
  CashMovementKind kind,
  Money amount,
  String reason,
) => ApprovalRequest(AccessAction.manualCashMovement, [
  session.id,
  session.openedAt,
  session.saleCount,
  session.movementCount,
  session.opening.minorUnits,
  session.cashSales.minorUnits,
  session.nonCashSales.minorUnits,
  session.creditSales.minorUnits,
  session.deposits.minorUnits,
  session.withdrawals.minorUnits,
  kind.name,
  amount.currency.code,
  amount.currency.fractionDigits,
  amount.minorUnits,
  reason.trim(),
]);
