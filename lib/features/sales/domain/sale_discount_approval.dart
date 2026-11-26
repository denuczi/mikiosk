import '../../access/domain/access_policy.dart';
import '../../access/domain/commercial_access.dart';
import 'sale_payments.dart';
import 'sale_quote.dart';

/// Exact operational quote and tender plan, without acquisition costs. The
/// repository independently rebuilds the quote before consuming approval.
ApprovalRequest saleDiscountApproval(
  SaleQuote quote,
  List<RecordedPayment> payments, {
  String? customerId,
  required int creditMinor,
}) {
  final h = quote.header;
  return ApprovalRequest(AccessAction.manualDiscount, [
    h.storeId,
    h.deviceId,
    h.draftId,
    h.draftVersion,
    h.packId,
    h.packVersion,
    h.currency.code,
    h.currency.fractionDigits,
    h.orderDiscountBasisPoints,
    h.subtotal.minorUnits,
    h.lineDiscount.minorUnits,
    h.orderDiscount.minorUnits,
    h.promotionDiscount.minorUnits,
    h.includedTax.minorUnits,
    h.addedTax.minorUnits,
    h.total.minorUnits,
    h.promotionId,
    h.promotionName,
    h.couponCode,
    for (final line in quote.lines)
      [
        line.productId,
        line.name,
        line.categoryId,
        line.unit.code,
        line.quantity,
        line.unitPrice.minorUnits,
        line.gross.minorUnits,
        line.lineDiscountBasisPoints,
        line.lineDiscount.minorUnits,
        line.orderDiscount.minorUnits,
        line.promotionDiscount.minorUnits,
        line.taxId,
        line.taxName,
        line.taxMode?.name,
        line.taxRateBasisPoints,
        line.tax.minorUnits,
        line.total.minorUnits,
      ],
    customerId,
    creditMinor,
    for (final p in payments)
      [
        p.kind.name,
        p.applied.minorUnits,
        p.received.minorUnits,
        p.change.minorUnits,
        p.reference,
      ],
  ]);
}
