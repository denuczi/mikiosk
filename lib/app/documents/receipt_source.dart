import 'package:intl/intl.dart';

import '../../core/domain/money.dart';
import '../../core/domain/quantity.dart';
import '../../core/domain/receipt_preferences.dart';
import '../../core/presentation/money_display.dart';
import '../../features/sales/domain/sale_payments.dart';
import '../../features/sales/domain/sales_repository.dart';
import '../../features/sales/domain/sale_receipt_code.dart';
import '../../features/settings/domain/store_profile.dart';
import '../../features/taxes/domain/tax_rate_label.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/payment_kind_label.dart';
import 'receipt_document.dart';

/// No mutable product, tax or payment configuration is consulted here.
ReceiptDocument saleReceipt({
  required RecordedSale sale,
  required StoreProfileInput profile,
  required ReceiptPreferences settings,
  required AppLocalizations l10n,
  required MoneyDisplay money,
  required String locale,
  required bool copy,
}) {
  final header = sale.quote.header;
  String amount(Money value) => money.formatWithCode(value);
  ReceiptBlock pair(String label, Money value, {bool strong = false}) =>
      ReceiptBlock(label, amount: amount(value), strong: strong);
  final blocks = <ReceiptBlock>[
    ...receiptIdentity(profile, l10n),
    const ReceiptBlock('', rule: true),
    ReceiptBlock(l10n.receiptSale, strong: true, center: true),
    if (copy) ReceiptBlock(l10n.receiptCopy, center: true),
    ReceiptBlock('${l10n.pdfSaleId}: ${sale.id}'),
    ReceiptBlock(
      DateFormat.yMMMd(locale).add_jm().format(
        DateTime.fromMillisecondsSinceEpoch(
          sale.finalizedAtUtcMs,
          isUtc: true,
        ).toLocal(),
      ),
    ),
    if (settings.showCustomer && sale.customer != null)
      ReceiptBlock('${l10n.checkoutCustomer}: ${sale.customer!.name}'),
    const ReceiptBlock('', rule: true),
    ReceiptBlock(l10n.salesItems, strong: true),
    for (final line in sale.quote.lines) ...[
      ReceiptBlock(line.name, strong: true),
      pair(
        '${ExactQuantity(line.quantity, line.unit).toDecimalString().replaceAll('.', money.decimalSeparator)} ${line.unit == QuantityUnit.each ? l10n.unitEach : line.unit.symbol} × ${amount(line.unitPrice)}',
        line.total,
      ),
      if ((line.lineDiscount + line.orderDiscount + line.promotionDiscount)
              .minorUnits !=
          0)
        pair(
          l10n.totalDiscount,
          line.lineDiscount + line.orderDiscount + line.promotionDiscount,
        ),
      if (line.taxName != null &&
          line.taxRateBasisPoints != null &&
          line.tax.minorUnits != 0)
        pair(
          '${line.taxName} ${TaxRateLabel.format(line.taxRateBasisPoints!, money.decimalSeparator)}%',
          line.tax,
        ),
    ],
    const ReceiptBlock('', rule: true),
    pair(l10n.subtotal, header.subtotal),
    if ((header.lineDiscount + header.orderDiscount + header.promotionDiscount)
            .minorUnits !=
        0)
      pair(
        l10n.totalDiscount,
        header.lineDiscount + header.orderDiscount + header.promotionDiscount,
      ),
    if (header.includedTax.minorUnits != 0)
      pair(l10n.salesTaxIncluded, header.includedTax),
    if (header.addedTax.minorUnits != 0)
      pair(l10n.salesTaxAdded, header.addedTax),
    const ReceiptBlock('', rule: true),
    pair(l10n.salesTotal, header.total, strong: true),
    const ReceiptBlock('', rule: true),
    ReceiptBlock(l10n.salesPayments, strong: true),
    for (final payment in sale.payments) ...[
      pair(paymentKindLabel(l10n, payment.kind), payment.applied),
      if (payment.kind == PaymentKind.cash) ...[
        pair(l10n.paymentReceived, payment.received),
        pair(l10n.paymentChange, payment.change),
      ],
    ],
    if (sale.customer case final customer?)
      if (customer.credit.minorUnits != 0)
        pair(l10n.salesOriginalCredit, customer.credit),
    if (settings.showSaleCode && SaleReceiptCode.encode(sale.id) != null) ...[
      const ReceiptBlock(''),
      ReceiptBlock(l10n.receiptScanHint, center: true),
      ReceiptBlock(SaleReceiptCode.encode(sale.id)!, qr: true),
    ],
    ...receiptFooter(profile, l10n),
  ];
  return ReceiptDocument(
    title: l10n.receiptSale,
    blocks: blocks,
    logo: profile.logo,
    characterNote: l10n.pdfCharacterNote,
  );
}

List<ReceiptBlock> receiptIdentity(
  StoreProfileInput profile,
  AppLocalizations l10n,
) => [
  ReceiptBlock(
    profile[StoreProfileField.businessName],
    strong: true,
    center: true,
  ),
  if (profile[StoreProfileField.legalName].isNotEmpty &&
      profile[StoreProfileField.legalName] !=
          profile[StoreProfileField.businessName])
    ReceiptBlock(profile[StoreProfileField.legalName], center: true),
  if (profile[StoreProfileField.taxId].isNotEmpty)
    ReceiptBlock(
      '${l10n.storeProfileTaxId}: ${profile[StoreProfileField.taxId]}',
      center: true,
    ),
  for (final field in [
    StoreProfileField.address,
    StoreProfileField.city,
    StoreProfileField.region,
    StoreProfileField.postalCode,
    StoreProfileField.country,
    StoreProfileField.phone,
    StoreProfileField.email,
    StoreProfileField.website,
  ])
    if (profile[field].isNotEmpty) ReceiptBlock(profile[field], center: true),
];

List<ReceiptBlock> receiptFooter(
  StoreProfileInput profile,
  AppLocalizations l10n,
) => [
  const ReceiptBlock(''),
  for (final line in profile[StoreProfileField.receiptFooter].split('\n'))
    if (line.isNotEmpty) ReceiptBlock(line, center: true),
  ReceiptBlock(l10n.pdfNonFiscal, center: true),
  ReceiptBlock(l10n.pdfCurrentIdentity, center: true),
];
