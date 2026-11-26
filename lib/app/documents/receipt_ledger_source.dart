import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../../core/data/app_database.dart';
import '../../core/domain/money.dart';
import '../../core/domain/quantity.dart';
import '../../core/presentation/money_display.dart';
import '../../features/customers/domain/customer.dart';
import '../../features/sales/domain/sale_payments.dart';
import '../../features/settings/domain/store_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/payment_kind_label.dart';
import 'receipt_document.dart';
import 'receipt_source.dart';

/// Read a sealed return, including the persisted allocations. Never infer the
/// returned value from the current catalog or recompute it from today's prices.
Future<ReceiptDocument> returnReceipt({
  required AppDatabase db,
  required StoreBusinessProfile profile,
  required String saleId,
  required String returnId,
  required AppLocalizations l10n,
  required MoneyDisplay money,
  required String locale,
}) => db.transaction(() async {
  final variables = [
    Variable.withString(returnId),
    Variable.withString(saleId),
    Variable.withString(profile.storeId),
  ];
  final event = await db.customSelect('''
SELECT r.*, s.currency_code, s.currency_fraction_digits
FROM sale_returns r JOIN sale_records s ON s.id=r.sale_id
WHERE r.id=? AND r.sale_id=? AND s.store_id=?
''', variables: variables).getSingleOrNull();
  if (event == null) throw StateError('Recorded return unavailable');
  final currency = Currency(
    event.read<String>('currency_code'),
    event.read<int>('currency_fraction_digits'),
  );
  final title = event.read<String>('kind') == 'cancellation'
      ? l10n.receiptCancellation
      : l10n.receiptReturn;
  final lines = await db.customSelect('''
SELECT r.quantity, r.net_minor, r.tax_minor, s.name, s.unit_code
FROM sale_return_lines r JOIN sale_line_records s ON s.sale_id=r.sale_id AND s.position=r.position
WHERE r.return_id=? AND r.sale_id=? ORDER BY r.position
''', variables: variables.take(2).toList()).get();
  final tenders = await db.customSelect('''
SELECT r.amount_minor, s.kind
FROM sale_return_payments r JOIN sale_payment_records s ON s.sale_id=r.sale_id AND s.position=r.position
WHERE r.return_id=? AND r.sale_id=? ORDER BY r.position
''', variables: variables.take(2).toList()).get();
  if (lines.isEmpty) throw const FormatException('Return has no lines');
  Money value(int minor) => Money(minor, currency);
  ReceiptBlock pair(String label, Money amount, {bool strong = false}) =>
      ReceiptBlock(label, amount: money.formatWithCode(amount), strong: strong);
  final total = value(event.read<int>('total_minor'));
  var lineTotal = value(0);
  var paymentTotal = value(0);
  final blocks = <ReceiptBlock>[
    ...receiptIdentity(profile.details, l10n),
    const ReceiptBlock(''),
    ReceiptBlock(title, strong: true, center: true),
    ReceiptBlock(l10n.receiptCopy, center: true),
    ReceiptBlock('${l10n.pdfNumber}: $returnId'),
    ReceiptBlock('${l10n.pdfSaleId}: $saleId'),
    ReceiptBlock(
      DateFormat.yMMMd(locale).add_Hm().format(
        DateTime.fromMillisecondsSinceEpoch(
          event.read<int>('recorded_at'),
          isUtc: true,
        ).toLocal(),
      ),
    ),
    ReceiptBlock('${l10n.returnReason}: ${event.read<String>('reason')}'),
    const ReceiptBlock(''),
    ReceiptBlock(l10n.returnSelectedLines, strong: true),
  ];
  for (final line in lines) {
    final unit = QuantityUnit.values.singleWhere(
      (u) => u.code == line.read<String>('unit_code'),
    );
    final qty = ExactQuantity(
      line.read<int>('quantity'),
      unit,
    ).toDecimalString().replaceAll('.', money.decimalSeparator);
    final net = value(line.read<int>('net_minor'));
    final tax = value(line.read<int>('tax_minor'));
    final amount = net + tax;
    lineTotal = lineTotal + amount;
    blocks.addAll([
      ReceiptBlock(line.read<String>('name'), strong: true),
      pair(
        '$qty ${unit == QuantityUnit.each ? l10n.unitEach : unit.symbol}',
        amount,
      ),
      if (tax.minorUnits != 0) pair(l10n.reportNetTax, tax),
    ]);
  }
  blocks.addAll([
    const ReceiptBlock(''),
    pair(l10n.returnTotal, total, strong: true),
  ]);
  for (final tender in tenders) {
    final amount = value(tender.read<int>('amount_minor'));
    paymentTotal = paymentTotal + amount;
    blocks.add(
      pair(
        paymentKindLabel(
          l10n,
          PaymentKind.values.byName(tender.read<String>('kind')),
        ),
        amount,
      ),
    );
  }
  if (total != lineTotal || total != paymentTotal) {
    throw const FormatException('Return amounts do not reconcile');
  }
  blocks.addAll(receiptFooter(profile.details, l10n));
  return ReceiptDocument(
    title: title,
    blocks: blocks,
    logo: profile.details.logo,
    characterNote: l10n.pdfCharacterNote,
  );
});

/// Repayments are account movements, not proof of a cash or card transaction.
ReceiptDocument repaymentReceipt({
  required CustomerAccountEntry entry,
  required String customerName,
  required StoreProfileInput profile,
  required AppLocalizations l10n,
  required MoneyDisplay money,
  required String locale,
}) {
  if (entry.kind != AccountEntryKind.repayment || entry.id == null) {
    throw StateError('Recorded repayment required');
  }
  return ReceiptDocument(
    title: l10n.receiptRepayment,
    logo: profile.logo,
    characterNote: l10n.pdfCharacterNote,
    blocks: [
      ...receiptIdentity(profile, l10n),
      const ReceiptBlock(''),
      ReceiptBlock(l10n.receiptRepayment, strong: true, center: true),
      ReceiptBlock(l10n.receiptCopy, center: true),
      ReceiptBlock('${l10n.pdfNumber}: ${entry.id}'),
      ReceiptBlock(
        DateFormat.yMMMd(locale).add_Hm().format(entry.createdAt.toLocal()),
      ),
      ReceiptBlock('${l10n.receiptCurrentCustomer}: $customerName'),
      ReceiptBlock(
        l10n.customerRepaymentEntry,
        strong: true,
        amount: money.formatWithCode(entry.amount),
      ),
      ReceiptBlock(
        l10n.receiptBalanceAfterPayment,
        amount: money.formatWithCode(entry.balanceAfter),
      ),
      if (entry.note != null) ReceiptBlock(entry.note!),
      ReceiptBlock(l10n.receiptRepaymentHint, small: true),
      ...receiptFooter(profile, l10n),
    ],
  );
}
