import '../domain/checkout_attempt.dart';
import '../domain/sale_quote.dart';
import '../domain/sales_repository.dart';

/// Operational views omit acquisition costs, but the authoritative snapshots
/// written to SQLite (including checkout attempts) retain them unchanged.
SaleQuote operationalQuote(SaleQuote quote) {
  if (quote.lines.every((line) => line.unitCost == null)) return quote;
  return SaleQuote(
    header: quote.header,
    lines: [
      for (final line in quote.lines)
        (
          productId: line.productId,
          name: line.name,
          categoryId: line.categoryId,
          unit: line.unit,
          quantity: line.quantity,
          unitPrice: line.unitPrice,
          unitCost: null,
          gross: line.gross,
          lineDiscountBasisPoints: line.lineDiscountBasisPoints,
          lineDiscount: line.lineDiscount,
          orderDiscount: line.orderDiscount,
          promotionDiscount: line.promotionDiscount,
          taxId: line.taxId,
          taxName: line.taxName,
          taxMode: line.taxMode,
          taxRateBasisPoints: line.taxRateBasisPoints,
          tax: line.tax,
          total: line.total,
        ),
    ],
  );
}

RecordedSale operationalSale(RecordedSale sale) {
  final quote = operationalQuote(sale.quote);
  if (identical(quote, sale.quote)) return sale;
  return RecordedSale(
    id: sale.id,
    finalizedAtUtcMs: sale.finalizedAtUtcMs,
    quote: quote,
    payments: sale.payments,
    customer: sale.customer,
    recordedBy: sale.recordedBy,
  );
}

CheckoutAttempt operationalAttempt(CheckoutAttempt attempt) {
  final quote = operationalQuote(attempt.quote);
  if (identical(quote, attempt.quote)) return attempt;
  return CheckoutAttempt(
    id: attempt.id,
    createdAtUtcMs: attempt.createdAtUtcMs,
    quote: quote,
    payments: attempt.payments,
    confirmedCount: attempt.confirmedCount,
    replacesId: attempt.replacesId,
    customer: attempt.customer,
  );
}
