import '../../access/domain/access_policy.dart';
import '../../access/domain/commercial_access.dart';

import '../../../core/domain/money.dart';
import 'sale_payments.dart';
import 'sale_quote.dart';
import 'sales_repository.dart';

enum SaleReturnKind { refund, cancellation }

enum SaleReturnFailure {
  unavailable,
  creditSale,
  invalidSelection,
  stale,
  pendingCheckout,
  cashRequired,
  insufficientCash,
  stockUnavailable,
  invalidReason,
  notConfirmed,
  pendingReturn,
}

final class SaleReturnException implements Exception {
  const SaleReturnException(this.reason);
  final SaleReturnFailure reason;
}

typedef ReturnSelection = ({int position, int quantity, bool restock});
typedef ReturnedLine = ({
  int position,
  int quantity,
  int restocked,
  int netMinor,
  int taxMinor,
  int? recoveredCostMinor,
});
typedef ReturnTender = ({int position, PaymentKind kind, int minor});
typedef ReturnEvent = ({
  String id,
  SaleReturnKind kind,
  int recordedAt,
  int totalMinor,
  String reason,
});
typedef ReturnProgress = ({int quantity, int restocked});

final class SaleReturnState {
  const SaleReturnState(
    this.sale,
    this.progress,
    this.count,
    this.refundedMinor,
    this.recent,
  );
  final RecordedSale sale;
  final Map<int, ReturnProgress> progress;
  final int count, refundedMinor;
  final List<ReturnEvent> recent;
  bool get hasCredit => (sale.customer?.credit.minorUnits ?? 0) > 0;
  int remaining(int position) =>
      sale.quote.lines[position].quantity - (progress[position]?.quantity ?? 0);
  bool get complete => List<int>.generate(
    sale.quote.lines.length,
    remaining,
  ).every((q) => q == 0);
}

final class SaleReturnPlan {
  const SaleReturnPlan({
    required this.saleId,
    required this.kind,
    required this.currency,
    required this.selections,
    required this.lines,
    required this.tenders,
    required this.total,
    required this.previousCount,
    required this.cashSessionId,
    required this.signature,
  });
  final String saleId, signature;
  final SaleReturnKind kind;
  final Currency currency;
  final List<ReturnSelection> selections;
  final List<ReturnedLine> lines;
  final List<ReturnTender> tenders;
  final Money total;
  final int previousCount;
  final int? cashSessionId;
}

/// Cumulative rounding: all slices together reproduce the original snapshot.
/// Allocate net revenue and tax separately so neither can become negative.
abstract final class ReturnAllocation {
  static int slice(
    int amount,
    int originalQuantity,
    int alreadyReturned,
    int quantity,
  ) {
    if (amount < 0 ||
        originalQuantity <= 0 ||
        alreadyReturned < 0 ||
        quantity < 0 ||
        alreadyReturned > originalQuantity ||
        quantity > originalQuantity - alreadyReturned) {
      throw const SaleReturnException(SaleReturnFailure.invalidSelection);
    }
    final denominator = BigInt.from(originalQuantity);
    BigInt cumulative(int q) =>
        (BigInt.from(amount) * BigInt.from(q) * BigInt.from(2) + denominator) ~/
        (denominator * BigInt.from(2));
    return (cumulative(alreadyReturned + quantity) -
            cumulative(alreadyReturned))
        .toInt();
  }

  /// Exact line allocation shared by the preview UI and the repository.
  static ({int netMinor, int taxMinor}) lineAmounts(
    SaleLineSnapshot line,
    int alreadyReturned,
    int quantity,
  ) => (
    netMinor: slice(
      line.total.minorUnits - line.tax.minorUnits,
      line.quantity,
      alreadyReturned,
      quantity,
    ),
    taxMinor: slice(
      line.tax.minorUnits,
      line.quantity,
      alreadyReturned,
      quantity,
    ),
  );

  /// Respect the existing tender order, including a non-cash prefix. Once a
  /// cash payment cannot be refunded, subsequent tenders are not reachable.
  static int maximumRefundable(List<ReturnTender> remaining, int cashLimit) {
    var cash = cashLimit < 0 ? 0 : cashLimit;
    var total = 0;
    for (final tender in remaining) {
      if (tender.kind == PaymentKind.cash) {
        if (tender.minor > cash) {
          return total + cash;
        }
        cash -= tender.minor;
      }
      total += tender.minor;
    }
    return total;
  }

  /// Original tender order is stable, and no tender can be refunded twice.
  static List<ReturnTender> tenders(
    RecordedSale sale,
    int previouslyRefunded,
    int amount,
  ) {
    var skip = previouslyRefunded;
    var left = amount;
    final result = <ReturnTender>[];
    for (var i = 0; i < sale.payments.length; i++) {
      final payment = sale.payments[i];
      final used = skip < payment.applied.minorUnits
          ? skip
          : payment.applied.minorUnits;
      skip -= used;
      final available = payment.applied.minorUnits - used;
      final take = available < left ? available : left;
      if (take > 0) {
        result.add((position: i, kind: payment.kind, minor: take));
        left -= take;
      }
    }
    if (skip != 0 || left != 0) {
      throw const SaleReturnException(SaleReturnFailure.invalidSelection);
    }
    return List<ReturnTender>.unmodifiable(result);
  }
}

final class PendingSaleReturn {
  const PendingSaleReturn(this.id, this.plan, this.reason, this.confirmed);
  final String id, reason;
  final SaleReturnPlan plan;
  final bool confirmed;
}

abstract interface class SaleReturnRepository {
  String newId();
  Future<SaleReturnState> load(String saleId);
  Future<SaleReturnPlan> preview(
    String saleId,
    SaleReturnKind kind,
    List<ReturnSelection> selections,
  );
  Future<String?> pendingSaleId();
  Future<PendingSaleReturn?> pending(String saleId);
  Future<PendingSaleReturn> prepare(
    SaleReturnPlan expected,
    String id,
    String reason, {
    OperationApproval? approval,
  });
  Future<void> abandon(String id, {required bool noRefundMade});
  Future<void> commit(
    SaleReturnPlan expected,
    String id,
    String reason, {
    required bool confirmed,
  });
}

ApprovalRequest saleReturnApproval(
  SaleReturnPlan plan,
  String id,
  String reason,
) => ApprovalRequest(AccessAction.refundOrVoid, [
  id,
  plan.saleId,
  plan.kind.name,
  plan.signature,
  plan.total.minorUnits,
  plan.currency.code,
  plan.currency.fractionDigits,
  reason.trim(),
]);
