import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mikiosk/app/documents/receipt_ledger_source.dart';
import 'package:mikiosk/app/documents/receipt_source.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/core/domain/receipt_preferences.dart';
import 'package:mikiosk/core/presentation/money_display.dart';
import 'package:mikiosk/features/customers/domain/customer.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/domain/sale_quote.dart';
import 'package:mikiosk/features/sales/domain/sales_repository.dart';
import 'package:mikiosk/features/settings/domain/store_profile.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/l10n/generated/app_localizations_en.dart';

void main() {
  final currency = Currency('USD', 2);
  Money m(int value) => Money(value, currency);
  final profile = StoreProfileInput({StoreProfileField.businessName: 'Shop'});
  final l10n = AppLocalizationsEn();
  final money = MoneyDisplay.forLocale('en');
  setUpAll(() => initializeDateFormatting('en'));

  RecordedSale sale({bool multiple = false}) => RecordedSale(
    id: '12345678-1234-7234-8234-123456789abc',
    finalizedAtUtcMs: 2000,
    quote: SaleQuote(
      header: (
        draftId: 'draft',
        draftVersion: 1,
        storeId: 'store',
        deviceId: 'device',
        packId: 'generic',
        packVersion: 1,
        currency: currency,
        orderDiscountBasisPoints: 0,
        subtotal: m(multiple ? 5000 : 2500),
        lineDiscount: m(0),
        orderDiscount: m(0),
        promotionDiscount: m(0),
        includedTax: m(0),
        addedTax: m(multiple ? 1000 : 500),
        total: m(multiple ? 6000 : 3000),
        promotionId: null,
        promotionName: null,
        couponCode: null,
      ),
      lines: [
        for (final id in ['product', if (multiple) 'product-2'])
          (
            productId: id,
            name: 'Original product',
            categoryId: null,
            unit: QuantityUnit.kilogram,
            quantity: 1250,
            unitPrice: m(2000),
            unitCost: m(1234),
            gross: m(2500),
            lineDiscountBasisPoints: 0,
            lineDiscount: m(0),
            orderDiscount: m(0),
            promotionDiscount: m(0),
            taxId: 'tax',
            taxName: 'Tax',
            taxMode: TaxMode.added,
            taxRateBasisPoints: 2000,
            tax: m(500),
            total: m(3000),
          ),
      ],
    ),
    customer: (id: 'customer', name: 'Private customer', credit: m(1000)),
    payments: PaymentEngine.settle(m(multiple ? 5000 : 2000), [
      PaymentInput(
        kind: PaymentKind.cash,
        applied: m(multiple ? 4500 : 1500),
        received: m(multiple ? 5000 : 2000),
      ),
      PaymentInput(
        kind: PaymentKind.debitCard,
        applied: m(500),
        reference: 'Private reference',
      ),
    ]),
  );

  test('receipt preserves historic money and measured quantity, excludes cost and private reference', () {
    final document = saleReceipt(
      sale: sale(),
      profile: profile,
      settings: const ReceiptPreferences(showSaleCode: false),
      l10n: l10n,
      money: money,
      locale: 'en',
      copy: true,
    );
    final all = document.blocks
        .map((block) => '${block.text} ${block.amount ?? ''}')
        .join('\n');
    expect(all, contains('Original product'));
    expect(all, contains('1.250 kg'));
    expect(all, contains('USD 30.00'));
    expect(all, contains('Tax 20% · ${l10n.receiptTaxAdded} USD 5.00'));
    expect(all, contains('${l10n.paymentChange} USD 5.00'));
    expect(all, contains('${l10n.salesOriginalCredit} USD 10.00'));
    expect(all, contains(l10n.receiptCopy));
    expect(all, isNot(contains(l10n.pdfCurrentIdentity)));
    expect(all, isNot(contains(l10n.pdfNonFiscal)));
    expect(all, contains(l10n.receiptNotInvoice));
    expect(all, isNot(contains(l10n.receiptNonFiscal)));
    final productIndex = document.blocks.indexWhere(
      (b) => b.text == 'Original product',
    );
    final subtotalIndex = document.blocks.indexWhere(
      (b) => b.text == l10n.subtotal,
    );
    expect(
      document.blocks
          .sublist(productIndex, subtotalIndex)
          .any((b) => b.text.contains('Tax 20%')),
      isFalse,
    );
    expect(document.blocks.any((b) => b.qr), isFalse);
    expect(
      document.blocks.any(
        (b) => b.amount == 'USD 25.00' && b.text.contains('1.250 kg'),
      ),
      isTrue,
    );
    expect(all, isNot(contains('USD 12.34')));
    expect(all, isNot(contains('Private reference')));
    expect(all, isNot(contains('Private customer')));
  });

  test('shared taxes are grouped once and the original total is preserved', () {
    final document = saleReceipt(
      sale: sale(multiple: true),
      profile: profile,
      settings: const ReceiptPreferences(),
      l10n: l10n,
      money: money,
      locale: 'en',
      copy: false,
    );
    final taxRows = document.blocks.where((b) => b.text.startsWith('Tax 20%'));
    expect(taxRows.single.amount, 'USD 10.00');
    expect(
      document.blocks.singleWhere((b) => b.text == l10n.subtotal).amount,
      'USD 50.00',
    );
    expect(
      document.blocks.singleWhere((b) => b.text == l10n.salesTotal).amount,
      'USD 60.00',
    );
    expect(
      document.blocks.where((b) => b.qr).single.text,
      'MIKIOSK:SALE:${sale().id}',
    );
  });

  test('customer is opt-in and the enabled QR contains only the sale ID', () {
    final document = saleReceipt(
      sale: sale(),
      profile: profile,
      settings: const ReceiptPreferences(
        showCustomer: true,
        showSaleCode: true,
      ),
      l10n: l10n,
      money: money,
      locale: 'en',
      copy: false,
    );
    expect(
      document.blocks.any((b) => b.text.contains('Private customer')),
      isTrue,
    );
    expect(
      document.blocks.where((b) => b.qr).single.text,
      'MIKIOSK:SALE:${sale().id}',
    );
    expect(document.blocks.any((b) => b.text == l10n.receiptCopy), isFalse);
  });

  test('repayment document preserves recorded account values without inventing a payment method', () {
    final entry = CustomerAccountEntry(
      id: 'entry',
      kind: AccountEntryKind.repayment,
      amount: m(500),
      balanceAfter: m(200),
      createdAt: DateTime.utc(2026),
    );
    final document = repaymentReceipt(
      entry: entry,
      customerName: 'Customer',
      profile: profile,
      l10n: l10n,
      money: money,
      locale: 'en',
    );
    expect(document.blocks.any((b) => b.amount == 'USD 5.00'), isTrue);
    expect(document.blocks.any((b) => b.amount == 'USD 2.00'), isTrue);
    expect(
      document.blocks.any((b) => b.text == l10n.receiptRepaymentHint),
      isTrue,
    );
  });
}
