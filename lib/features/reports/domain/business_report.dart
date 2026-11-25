import '../../../core/domain/money.dart';
import '../../sales/domain/sale_history_filter.dart';
import '../../sales/domain/sale_payments.dart';

/// A period report recognizes refunds on their own date. The history summary
/// instead follows the selected original sales and all their finalized returns.
final class SalesReport {
  const SalesReport({
    required this.gross,
    required this.discounts,
    required this.invoiced,
    required this.refunded,
    required this.tax,
    required this.knownCost,
    required this.missingCosts,
    required this.count,
    required this.returnCount,
    required this.credit,
    required this.payments,
  });
  final Money gross, discounts, invoiced, refunded, tax, knownCost, credit;
  final int missingCosts, count, returnCount;
  final Map<PaymentKind, Money> payments;
  Money get netBilled => invoiced - refunded;
  Money get netRevenue => netBilled - tax;
  Money? get grossProfit => missingCosts == 0 ? netRevenue - knownCost : null;
}

final class ExpenseReport {
  const ExpenseReport(
    this.operating,
    this.inventory,
    this.investment,
    this.other,
    this.unclassified,
    this.unclassifiedCount,
  );
  final Money operating, inventory, investment, other, unclassified;
  final int unclassifiedCount;
  Money get total => operating + inventory + investment + other + unclassified;
}

final class InventoryReport {
  const InventoryReport(
    this.retail,
    this.knownCost,
    this.products,
    this.missingCosts,
    this.archivedWithStock,
    this.unavailableProducts,
  );
  final Money retail, knownCost;
  final int products, missingCosts, archivedWithStock, unavailableProducts;
}

final class ReceivableReport {
  const ReceivableReport(this.balance, this.customers, this.debtors);
  final Money balance;
  final int customers, debtors;
}

final class CashReport {
  const CashReport(
    this.salesCash,
    this.refunds,
    this.deposits,
    this.withdrawals,
    this.difference,
    this.closedCount,
    this.openExpected,
  );
  final Money salesCash, refunds, deposits, withdrawals, difference;
  final Money? openExpected;
  final int closedCount;
}

final class ReportRank {
  const ReportRank(this.name, this.amount);
  final String name;
  final Money amount;
}

final class BusinessReport {
  const BusinessReport(
    this.sales,
    this.expenses,
    this.inventory,
    this.debts,
    this.cash,
    this.products,
    this.categories,
    this.asOf,
  );
  final SalesReport sales;
  final ExpenseReport expenses;
  final InventoryReport inventory;
  final List<ReceivableReport> debts;
  final CashReport cash;
  final List<ReportRank> products, categories;
  final DateTime asOf;

  /// Only classified operating costs are deducted; this is not statutory profit.
  Money? get operatingResult {
    final profit = sales.grossProfit;
    return profit == null || expenses.unclassifiedCount != 0
        ? null
        : profit - expenses.operating;
  }
}

enum ReportTrend { threeMonths, sixMonths, year, allYears }

final class ReportBucket {
  const ReportBucket(this.start, this.until, this.revenue, this.expenses);
  final DateTime start, until;
  final Money revenue, expenses;
}

abstract interface class BusinessReportRepository {
  Future<List<Currency>> currencies();
  Future<BusinessReport> load(Currency currency, HistoryDateBounds bounds);
  Future<List<ReportBucket>> trend(Currency currency, ReportTrend period);
  Future<List<SalesReport>> history(
    SaleHistoryFilter filter, {
    String? customerId,
  });
}
