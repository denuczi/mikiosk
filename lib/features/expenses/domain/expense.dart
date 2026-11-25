import '../../../core/domain/money.dart';
import '../../sales/domain/sale_payments.dart';

enum ExpenseFailure {
  invalidInput,
  duplicateCategory,
  categoryLimit,
  categoryUnavailable,
  categoryInUse,
  stale,
  cashRequired,
  pendingCheckout,
  insufficientCash,
  cashCapacity,
  alreadyReversed,
  reportingOverflow,
}

final class ExpenseException implements Exception {
  const ExpenseException(this.reason);
  final ExpenseFailure reason;
}

enum ExpenseNature { unclassified, operating, inventory, investment, other }

final class ExpenseCategory {
  const ExpenseCategory(
    this.id,
    this.name,
    this.archived, {
    this.usageCount = 0,
    this.nature = ExpenseNature.unclassified,
  });
  final int id;
  final String name;
  final bool archived;
  final int usageCount;
  final ExpenseNature nature;
}

final class Expense {
  const Expense({
    required this.sequence,
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.payment,
    required this.recordedAt,
    required this.reversed,
    this.reference,
    this.reversalOf,
    this.originalSequence,
    this.cashSessionId,
    this.nature = ExpenseNature.unclassified,
  });
  final int sequence;
  final String id;
  final ExpenseCategory category;
  final String description;
  final Money amount;
  final PaymentKind payment;
  final int recordedAt;
  final bool reversed;
  final ExpenseNature nature;
  final String? reference;
  final String? reversalOf;
  final int? originalSequence;
  final int? cashSessionId;
  bool get isReversal => reversalOf != null;
  bool get canReverse => !isReversal && !reversed;
}

final class ExpenseCashContext {
  const ExpenseCashContext(
    this.sessionId,
    this.available,
    this.pendingCheckout,
  );
  final int? sessionId;
  final Money? available;
  final bool pendingCheckout;
}

final class ExpenseInput {
  const ExpenseInput({
    required this.id,
    required this.categoryId,
    required this.description,
    required this.amount,
    required this.payment,
    this.reference,
    this.cashSessionId,
  });
  final String id;
  final int categoryId;
  final String description;
  final Money amount;
  final PaymentKind payment;
  final String? reference;
  final int? cashSessionId;
}

abstract interface class ExpenseRepository {
  static const pageSize = 30;
  static const categoryLimit = 200;
  String newId();
  Future<List<ExpenseCategory>> categories();
  Future<void> createCategory(
    String name, {
    ExpenseNature nature = ExpenseNature.unclassified,
  });
  Future<void> updateCategory(
    ExpenseCategory category,
    String name,
    ExpenseNature nature,
  );
  Future<void> deleteCategory(ExpenseCategory category);
  Future<void> setCategoryArchived(ExpenseCategory category, bool archived);
  Future<ExpenseCashContext> cashContext();
  Future<List<Currency>> currencies();
  Future<List<Expense>> history({
    int? before,
    ExpenseFilter filter = const ExpenseFilter(),
  });
  Future<ExpenseSummary> summary(ExpenseFilter filter);
  Future<List<ExpenseBucket>> trend(
    Currency currency,
    ExpenseTrendPeriod period,
  );
  Future<void> record(ExpenseInput input);
  Future<void> reverse(
    Expense original,
    String id,
    String reason,
    int? cashSessionId,
  );
}

/// Shared query criteria. UTC start is inclusive, end is exclusive.
enum ExpenseStatus { all, active, reversed, reversals }

enum ExpenseTrendPeriod { threeMonths, sixMonths, year, allYears }

final class ExpenseFilter {
  const ExpenseFilter({
    this.search = '',
    this.categoryId,
    this.payment,
    this.currency,
    this.fromUtcMs,
    this.untilUtcMs,
    this.status = ExpenseStatus.all,
  });
  final String search;
  final int? categoryId;
  final PaymentKind? payment;
  final Currency? currency;
  final int? fromUtcMs;
  final int? untilUtcMs;
  final ExpenseStatus status;
}

final class ExpenseCategoryTotal {
  const ExpenseCategoryTotal(this.name, this.net);
  final String name;
  final Money net;
}

final class ExpenseSummary {
  const ExpenseSummary({
    required this.gross,
    required this.refunds,
    required this.cashGross,
    required this.count,
    required this.categories,
  });
  final Money gross;
  final Money refunds;
  final Money cashGross;
  final int count;
  final List<ExpenseCategoryTotal> categories;
  Money get net => gross - refunds;
}

/// Bucket boundaries are local calendar boundaries; values are exact Money.
final class ExpenseBucket {
  const ExpenseBucket(this.start, this.until, this.net);
  final DateTime start;
  final DateTime until;
  final Money net;
}
