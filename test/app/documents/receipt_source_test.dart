import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mikiosk/app/documents/pdf_font_assets.dart';
import 'package:mikiosk/app/documents/receipt_document.dart';
import 'package:mikiosk/app/documents/receipt_ledger_source.dart';
import 'package:mikiosk/app/documents/receipt_pdf.dart';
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
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:mikiosk/l10n/generated/app_localizations_en.dart';
import 'package:mikiosk/l10n/generated/app_localizations_es.dart';
import 'package:mikiosk/l10n/generated/app_localizations_pt.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final currency = Currency('USD', 2);
  Money m(int value) => Money(value, currency);
  final profile = StoreProfileInput({StoreProfileField.businessName: 'Shop'});
  final l10n = AppLocalizationsEn();
  final money = MoneyDisplay.forLocale('en');
  setUpAll(() async {
    for (final locale in ['en', 'es', 'pt']) {
      await initializeDateFormatting(locale);
    }
  });

  RecordedSale sale({
    bool multiple = false,
    bool measured = true,
    int creditMinor = 1000,
    List<PaymentInput>? inputs,
  }) => RecordedSale(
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
            unit: measured ? QuantityUnit.kilogram : QuantityUnit.each,
            quantity: measured ? 1250 : 1,
            unitPrice: m(measured ? 2000 : 2500),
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
    customer: (
      id: 'customer',
      name: 'Private customer',
      credit: m(creditMinor),
    ),
    payments: PaymentEngine.settle(
      m((multiple ? 6000 : 3000) - creditMinor),
      inputs ??
          [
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
          ],
    ),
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
    expect(all, contains('${l10n.receiptCreditAtPurchase} USD 10.00'));
    expect(all, contains('${l10n.receiptPaidAtPurchase} USD 20.00'));
    expect(document.title, l10n.receiptCreditPurchase);
    expect(all, isNot(contains(l10n.salesOriginalCredit)));
    expect(document.blocks.last.text, l10n.receiptNotInvoice);
    expect(document.blocks.last.small, isTrue);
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
    expect(
      document.blocks
          .singleWhere((b) => b.text == l10n.receiptBalanceAfterPayment)
          .amount,
      'USD 2.00',
    );
    expect(document.blocks.last.text, l10n.receiptNotInvoice);
    expect(document.blocks.last.small, isTrue);
    expect(
      document.blocks.any((b) => b.text == l10n.receiptRepaymentHint),
      isTrue,
    );
  });

  ReceiptDocument receiptFor(RecordedSale recorded) => saleReceipt(
    sale: recorded,
    profile: profile,
    settings: const ReceiptPreferences(showCustomer: true),
    l10n: l10n,
    money: money,
    locale: 'en',
    copy: false,
  );

  test('exact cash payment omits duplicate applied amount and zero change', () {
    final document = receiptFor(
      sale(
        measured: false,
        creditMinor: 0,
        inputs: [PaymentInput(kind: PaymentKind.cash, applied: m(3000))],
      ),
    );
    expect(document.title, l10n.receiptSale);
    expect(
      document.blocks.singleWhere((b) => b.text == l10n.paymentReceived).amount,
      'USD 30.00',
    );
    expect(document.blocks.any((b) => b.text == l10n.paymentCash), isFalse);
    expect(document.blocks.any((b) => b.text == l10n.paymentChange), isFalse);
    expect(document.blocks.any((b) => b.text == '1 × USD 25.00'), isTrue);
    expect(document.blocks.any((b) => b.text == l10n.salesItems), isFalse);
    expect(
      document.blocks
          .where((b) => b.text == l10n.receiptNotInvoice)
          .single
          .small,
      isTrue,
    );
  });

  test('cash overpayment preserves received and nonzero change', () {
    final document = receiptFor(
      sale(
        creditMinor: 0,
        inputs: [
          PaymentInput(
            kind: PaymentKind.cash,
            applied: m(3000),
            received: m(4000),
          ),
        ],
      ),
    );
    expect(
      document.blocks.singleWhere((b) => b.text == l10n.paymentReceived).amount,
      'USD 40.00',
    );
    expect(
      document.blocks.singleWhere((b) => b.text == l10n.paymentChange).amount,
      'USD 10.00',
    );
    expect(document.blocks.any((b) => b.text == l10n.paymentCash), isFalse);
  });

  test('single noncash payment identifies method without repeating total', () {
    final document = receiptFor(
      sale(
        creditMinor: 0,
        inputs: [PaymentInput(kind: PaymentKind.debitCard, applied: m(3000))],
      ),
    );
    expect(
      document.blocks
          .singleWhere(
            (b) =>
                b.text == '${l10n.receiptPaymentMethod}: ${l10n.paymentDebit}',
          )
          .amount,
      isNull,
    );
    expect(document.blocks.any((b) => b.text == l10n.paymentReceived), isFalse);
  });

  test(
    'mixed payments retain applied amounts and omit redundant cash fields',
    () {
      final document = receiptFor(
        sale(
          creditMinor: 0,
          inputs: [
            PaymentInput(kind: PaymentKind.cash, applied: m(1000)),
            PaymentInput(kind: PaymentKind.debitCard, applied: m(2000)),
          ],
        ),
      );
      expect(
        document.blocks.singleWhere((b) => b.text == l10n.paymentCash).amount,
        'USD 10.00',
      );
      expect(
        document.blocks.singleWhere((b) => b.text == l10n.paymentDebit).amount,
        'USD 20.00',
      );
      expect(
        document.blocks.any(
          (b) => b.text == l10n.paymentReceived || b.text == l10n.paymentChange,
        ),
        isFalse,
      );
    },
  );

  test(
    'fully unpaid purchase has original debt, zero paid and no payment section',
    () {
      final document = receiptFor(sale(creditMinor: 3000, inputs: []));
      expect(document.title, l10n.receiptCreditPurchase);
      expect(
        document.blocks
            .singleWhere((b) => b.text == l10n.receiptPaidAtPurchase)
            .amount,
        'USD 0.00',
      );
      expect(
        document.blocks
            .singleWhere((b) => b.text == l10n.receiptCreditAtPurchase)
            .amount,
        'USD 30.00',
      );
      expect(document.blocks.any((b) => b.text == l10n.salesPayments), isFalse);
      expect(
        document.blocks.any((b) => b.text == l10n.receiptCreditHint),
        isTrue,
      );
    },
  );

  test(
    'partial credit with one exact cash payment avoids duplicate paid amount',
    () {
      final document = receiptFor(
        sale(
          inputs: [PaymentInput(kind: PaymentKind.cash, applied: m(2000))],
        ),
      );
      expect(
        document.blocks
            .singleWhere((b) => b.text == l10n.receiptPaidAtPurchase)
            .amount,
        'USD 20.00',
      );
      expect(
        document.blocks
            .singleWhere((b) => b.text == l10n.receiptCreditAtPurchase)
            .amount,
        'USD 10.00',
      );
      expect(
        document.blocks.any(
          (b) => b.text == '${l10n.receiptPaymentMethod}: ${l10n.paymentCash}',
        ),
        isTrue,
      );
      expect(
        document.blocks.any((b) => b.text == l10n.paymentReceived),
        isFalse,
      );
    },
  );

  for (final (locale, strings, title, paidLabel, debtLabel, footer)
      in <(String, AppLocalizations, String, String, String, String)>[
        (
          'en',
          AppLocalizationsEn(),
          'Credit purchase receipt',
          'Paid at purchase',
          'Unpaid at purchase',
          'Not a tax invoice',
        ),
        (
          'es',
          AppLocalizationsEs(),
          'Ticket de compra a crédito',
          'Pagado al comprar',
          'Pendiente al comprar',
          'No sustituye a una factura',
        ),
        (
          'pt',
          AppLocalizationsPt(),
          'Comprovante de compra a prazo',
          'Pago na compra',
          'Saldo a pagar na compra',
          'Não substitui a nota fiscal',
        ),
      ]) {
    test(
      '$locale credit receipt is localized and renders at 58 and 80 mm',
      () async {
        final display = MoneyDisplay.forLocale(locale);
        final recorded = sale(creditMinor: 3000, inputs: []);
        final document = saleReceipt(
          sale: recorded,
          profile: profile,
          settings: const ReceiptPreferences(showCustomer: true),
          l10n: strings,
          money: display,
          locale: locale,
          copy: true,
        );
        expect(document.title, title);
        expect(
          document.blocks.singleWhere((b) => b.text == paidLabel).amount,
          display.formatWithCode(m(0)),
        );
        expect(
          document.blocks.singleWhere((b) => b.text == debtLabel).amount,
          display.formatWithCode(m(3000)),
        );
        expect(
          document.blocks.any((b) => b.text == strings.receiptProducts),
          isTrue,
        );
        expect(
          document.blocks.any((b) => b.text.contains('Private customer')),
          isTrue,
        );
        expect(document.blocks.last.text, footer);
        expect(document.blocks.last.small, isTrue);
        final ordinary = saleReceipt(
          sale: sale(
            creditMinor: 0,
            inputs: [PaymentInput(kind: PaymentKind.cash, applied: m(3000))],
          ),
          profile: profile,
          settings: const ReceiptPreferences(),
          l10n: strings,
          money: display,
          locale: locale,
          copy: false,
        );
        expect(ordinary.title, strings.receiptSale);
        expect(
          ordinary.blocks
              .singleWhere((b) => b.text == strings.paymentReceived)
              .amount,
          display.formatWithCode(m(3000)),
        );
        expect(
          ordinary.blocks.any(
            (b) =>
                b.text == strings.salesItems ||
                b.text == strings.paymentCash ||
                b.text == strings.paymentChange,
          ),
          isFalse,
        );
        expect(ordinary.blocks.last.text, footer);
        final payment = repaymentReceipt(
          entry: CustomerAccountEntry(
            id: 'payment',
            kind: AccountEntryKind.repayment,
            amount: m(1000),
            balanceAfter: m(2000),
            createdAt: DateTime.utc(2026),
          ),
          customerName: 'Customer',
          profile: profile,
          l10n: strings,
          money: display,
          locale: locale,
        );
        expect(payment.title, strings.receiptRepayment);
        expect(
          payment.blocks
              .singleWhere((b) => b.text == strings.receiptBalanceAfterPayment)
              .amount,
          display.formatWithCode(m(2000)),
        );
        expect(payment.blocks.last.text, footer);
        final fonts = await loadPdfFonts();
        for (final paper in [ReceiptPaper.thermal58, ReceiptPaper.thermal80]) {
          final pdf = await renderReceipt(
            ReceiptRenderRequest(
              document,
              ReceiptPreferences(paper: paper),
              fonts,
            ),
          );
          expect(pdf.pageCount, 1);
          expect(pdf.unsupportedGlyphs, isFalse);
          expect(pdf.bytes, isNotEmpty);
        }
      },
    );
  }
}
