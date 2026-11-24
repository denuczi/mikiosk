import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../taxes/domain/tax_rule.dart';
import '../domain/sale_payments.dart';
import '../domain/sale_quote.dart';

/// The only translation between relational sale rows and domain snapshots.
abstract final class SaleRecordMapper {
  static SaleRecordsCompanion header(
    String id,
    int finalizedAt,
    SaleQuoteHeader value,
  ) => SaleRecordsCompanion.insert(
    id: id,
    draftId: value.draftId,
    draftVersion: value.draftVersion,
    storeId: value.storeId,
    deviceId: value.deviceId,
    finalizedAt: finalizedAt,
    packId: value.packId,
    packVersion: value.packVersion,
    currencyCode: value.currency.code,
    currencyFractionDigits: value.currency.fractionDigits,
    orderDiscountBasisPoints: value.orderDiscountBasisPoints,
    subtotalMinor: value.subtotal.minorUnits,
    lineDiscountMinor: value.lineDiscount.minorUnits,
    orderDiscountMinor: value.orderDiscount.minorUnits,
    promotionDiscountMinor: value.promotionDiscount.minorUnits,
    includedTaxMinor: value.includedTax.minorUnits,
    addedTaxMinor: value.addedTax.minorUnits,
    totalMinor: value.total.minorUnits,
    promotionId: Value(value.promotionId),
    promotionName: Value(value.promotionName),
    couponCode: Value(value.couponCode),
  );

  static SaleLineRecordsCompanion line(
    String id,
    int position,
    SaleLineSnapshot value,
  ) => SaleLineRecordsCompanion.insert(
    saleId: id,
    position: position,
    productId: value.productId,
    name: value.name,
    categoryId: Value(value.categoryId),
    unitCode: value.unit.code,
    quantity: value.quantity,
    unitPriceMinor: value.unitPrice.minorUnits,
    unitCostMinor: Value(value.unitCost?.minorUnits),
    grossMinor: value.gross.minorUnits,
    lineDiscountBasisPoints: value.lineDiscountBasisPoints,
    lineDiscountMinor: value.lineDiscount.minorUnits,
    orderDiscountMinor: value.orderDiscount.minorUnits,
    promotionDiscountMinor: value.promotionDiscount.minorUnits,
    taxId: Value(value.taxId),
    taxName: Value(value.taxName),
    taxMode: Value(value.taxMode?.name),
    taxRateBasisPoints: Value(value.taxRateBasisPoints),
    taxMinor: value.tax.minorUnits,
    totalMinor: value.total.minorUnits,
  );

  static SalePaymentRecordsCompanion payment(
    String id,
    int position,
    RecordedPayment value,
  ) => SalePaymentRecordsCompanion.insert(
    saleId: id,
    position: position,
    kind: value.kind.name,
    appliedMinor: value.applied.minorUnits,
    receivedMinor: value.received.minorUnits,
    changeMinor: value.change.minorUnits,
    reference: Value(value.reference),
  );

  static Currency currency(SaleRecord row) =>
      Currency(row.currencyCode, row.currencyFractionDigits);

  static SaleQuoteHeader readHeader(SaleRecord row) {
    final unit = currency(row);
    return (
      draftId: row.draftId,
      draftVersion: row.draftVersion,
      storeId: row.storeId,
      deviceId: row.deviceId,
      packId: row.packId,
      packVersion: row.packVersion,
      currency: unit,
      orderDiscountBasisPoints: row.orderDiscountBasisPoints,
      subtotal: Money(row.subtotalMinor, unit),
      lineDiscount: Money(row.lineDiscountMinor, unit),
      orderDiscount: Money(row.orderDiscountMinor, unit),
      promotionDiscount: Money(row.promotionDiscountMinor, unit),
      includedTax: Money(row.includedTaxMinor, unit),
      addedTax: Money(row.addedTaxMinor, unit),
      total: Money(row.totalMinor, unit),
      promotionId: row.promotionId,
      promotionName: row.promotionName,
      couponCode: row.couponCode,
    );
  }

  static SaleLineSnapshot readLine(SaleLineRecord row, Currency currency) => (
    productId: row.productId,
    name: row.name,
    categoryId: row.categoryId,
    unit: QuantityUnit.fromCode(row.unitCode),
    quantity: row.quantity,
    unitPrice: Money(row.unitPriceMinor, currency),
    unitCost: row.unitCostMinor == null
        ? null
        : Money(row.unitCostMinor!, currency),
    gross: Money(row.grossMinor, currency),
    lineDiscountBasisPoints: row.lineDiscountBasisPoints,
    lineDiscount: Money(row.lineDiscountMinor, currency),
    orderDiscount: Money(row.orderDiscountMinor, currency),
    promotionDiscount: Money(row.promotionDiscountMinor, currency),
    taxId: row.taxId,
    taxName: row.taxName,
    taxMode: row.taxMode == null ? null : TaxMode.values.byName(row.taxMode!),
    taxRateBasisPoints: row.taxRateBasisPoints,
    tax: Money(row.taxMinor, currency),
    total: Money(row.totalMinor, currency),
  );

  static RecordedPayment readPayment(
    SalePaymentRecord row,
    Currency currency,
  ) => (
    kind: PaymentKind.values.byName(row.kind),
    applied: Money(row.appliedMinor, currency),
    received: Money(row.receivedMinor, currency),
    change: Money(row.changeMinor, currency),
    reference: row.reference,
  );
}
