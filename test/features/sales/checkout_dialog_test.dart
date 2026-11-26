import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/sales/domain/checkout_attempt.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/domain/sale_quote.dart';
import 'package:mikiosk/features/sales/domain/sales_repository.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';
import 'package:mikiosk/features/sales/presentation/widgets/checkout_dialog.dart';
import 'package:mikiosk/features/sales/presentation/widgets/sale_detail_dialog.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

SaleQuote _quote() {
  final currency = Currency('USD', 2);
  final total = Money(1000, currency);
  final zero = Money(0, currency);
  return SaleQuote(
    header: (
      draftId: 'draft',
      draftVersion: 1,
      storeId: 'store',
      deviceId: 'device',
      packId: 'generic',
      packVersion: 1,
      currency: currency,
      orderDiscountBasisPoints: 0,
      subtotal: total,
      lineDiscount: zero,
      orderDiscount: zero,
      promotionDiscount: zero,
      includedTax: zero,
      addedTax: zero,
      total: total,
      promotionId: null,
      promotionName: null,
      couponCode: null,
    ),
    lines: [
      (
        productId: 'product',
        name: 'Coffee',
        categoryId: null,
        unit: QuantityUnit.each,
        quantity: 1,
        unitPrice: total,
        unitCost: null,
        gross: total,
        lineDiscountBasisPoints: 0,
        lineDiscount: zero,
        orderDiscount: zero,
        promotionDiscount: zero,
        taxId: null,
        taxName: null,
        taxMode: null,
        taxRateBasisPoints: null,
        tax: zero,
        total: total,
      ),
    ],
  );
}

// The real repository's transactions have their own integration tests. This
// fake makes the UI's call order, recovery and absence of a second prompt observable.
final class _CheckoutFake implements CheckoutRepository, SalesRepository {
  final quote = _quote();
  CheckoutAttempt? attempt;
  RecordedSale? sale;
  int confirmations = 0;
  int completions = 0;
  int abandons = 0;
  bool failCompletion = false;

  @override
  Future<SaleQuote> prepare(String storeId) async => quote;

  @override
  Future<CheckoutAttempt?> pending(String storeId) async => attempt;

  @override
  Future<CheckoutAttempt> begin(
    SaleQuote expected,
    List<PaymentInput> inputs, {
    String? customerId,
    Money? credit,
    OperationApproval? approval,
  }) async {
    final created = CheckoutAttempt(
      id: 'attempt',
      createdAtUtcMs: 1,
      quote: expected,
      payments: PaymentEngine.settle(expected.header.total, inputs),
      confirmedCount: 0,
    );
    attempt = created;
    return created;
  }

  @override
  Future<CheckoutAttempt> confirmPayment(
    String storeId,
    String attemptId,
    int position,
  ) async {
    confirmations++;
    final current = attempt!;
    expect(position, current.confirmedCount);
    final updated = CheckoutAttempt(
      id: current.id,
      createdAtUtcMs: current.createdAtUtcMs,
      quote: current.quote,
      payments: current.payments,
      confirmedCount: position + 1,
    );
    attempt = updated;
    return updated;
  }

  @override
  Future<RecordedSale> complete(String storeId, String attemptId) async {
    completions++;
    final current = attempt!;
    expect(current.isFullyConfirmed, isTrue);
    if (failCompletion) throw StateError('Simulated write failure');
    final result = RecordedSale(
      id: current.id,
      finalizedAtUtcMs: 2,
      quote: current.quote,
      payments: current.payments,
    );
    sale = result;
    attempt = null;
    return result;
  }

  @override
  Future<RecordedSale?> find(String storeId, String saleId) async => sale;

  @override
  Future<RecordedSale?> findByDraft(String storeId, String draftId) async =>
      sale;

  @override
  Future<List<SaleHistoryEntry>> history(
    String storeId, {
    String? customerId,
    SaleHistoryFilter filter = const SaleHistoryFilter(),
    SaleHistoryCursor? before,
    int limit = 50,
  }) async => [];

  @override
  Future<RecordedSale> finalize(
    SaleQuote expected,
    List<PaymentInput> inputs, {
    OperationApproval? approval,
  }) => throw UnsupportedError('Checkout must use the durable attempt');

  @override
  Future<void> abandonUnpaid(String storeId, String attemptId) async {
    expect(attempt?.id, attemptId);
    expect(attempt?.confirmedCount, 0);
    abandons++;
    attempt = null;
  }

  @override
  Future<CheckoutAttempt> replaceRemaining(
    String storeId,
    String attemptId,
    int expectedConfirmedCount,
    List<PaymentInput> remaining,
  ) => throw UnsupportedError('Not used in this test');
}

Future<void> _open(
  WidgetTester tester,
  _CheckoutFake repository,
  ValueChanged<bool?> onResult, {
  ValueChanged<RecordedSale>? onCompleted,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              onResult(
                await showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => CheckoutDialog(
                    storeId: 'store',
                    sales: repository,
                    checkout: repository,
                    onCompleted: onCompleted,
                  ),
                ),
              );
            },
            child: const Text('Open checkout'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open checkout'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  final confirm = find.byKey(const Key('checkout-confirm-payment'));
  testWidgets('last confirmation registers sale and returns to POS', (
    tester,
  ) async {
    final repo = _CheckoutFake();
    bool? result;
    final completed = <RecordedSale>[];
    await _open(
      tester,
      repo,
      (value) => result = value,
      onCompleted: completed.add,
    );
    await _tap(tester, find.text('Exact amount'));
    await _tap(tester, find.byKey(const Key('checkout-prepare')));
    expect(repo.confirmations, 0);
    expect(repo.completions, 0);
    expect(completed, isEmpty);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);
    expect(find.text('Confirm and register sale'), findsOneWidget);
    await _tap(tester, confirm);
    expect(repo.confirmations, 1);
    expect(repo.completions, 1);
    expect(completed.single.id, repo.sale!.id);
    expect(result, isTrue);
    expect(find.byType(CheckoutDialog), findsNothing);
  });

  testWidgets('unpaid checkout confirmation cannot be opened twice', (
    tester,
  ) async {
    final repository = _CheckoutFake();
    await repository.begin(repository.quote, [
      PaymentInput(
        kind: PaymentKind.debitCard,
        applied: repository.quote.header.total,
      ),
    ]);
    await _open(tester, repository, (_) {});
    final abandon = find.widgetWithText(TextButton, 'Cancel unpaid checkout');
    final callback = tester.widget<TextButton>(abandon).onPressed!;
    callback();
    callback();
    await tester.pumpAndSettle();
    expect(find.text('No money received'), findsOneWidget);
    await _tap(tester, find.widgetWithText(TextButton, 'Cancel'));
    expect(repository.abandons, 0);
    expect(repository.attempt, isNotNull);
    await _tap(tester, abandon);
    await _tap(tester, find.widgetWithText(FilledButton, 'No money received'));
    expect(repository.abandons, 1);
    expect(repository.attempt, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('split checkout completes only after last payment', (
    tester,
  ) async {
    final repo = _CheckoutFake();
    final part = Money(500, repo.quote.header.currency);
    await repo.begin(repo.quote, [
      PaymentInput(kind: PaymentKind.cash, applied: part, received: part),
      PaymentInput(kind: PaymentKind.debitCard, applied: part),
    ]);
    bool? result;
    await _open(tester, repo, (value) => result = value);
    await _tap(tester, confirm);
    expect(repo.confirmations, 1);
    expect(repo.completions, 0);
    expect(result, isNull);
    await _tap(tester, confirm);
    expect(repo.confirmations, 2);
    expect(repo.completions, 1);
    expect(result, isTrue);
  });

  testWidgets('failed final write retries without confirming money twice', (
    tester,
  ) async {
    final repo = _CheckoutFake()..failCompletion = true;
    await repo.begin(repo.quote, [
      PaymentInput(
        kind: PaymentKind.debitCard,
        applied: repo.quote.header.total,
      ),
    ]);
    bool? result;
    await _open(tester, repo, (value) => result = value);
    await _tap(tester, confirm);
    expect(repo.confirmations, 1);
    expect(repo.completions, 1);
    expect(repo.attempt!.isFullyConfirmed, isTrue);
    expect(find.byKey(const Key('checkout-confirm-payment')), findsNothing);
    expect(result, isNull);
    repo.failCompletion = false;
    await _tap(tester, find.text('Retry'));
    expect(repo.confirmations, 1);
    expect(repo.completions, 2);
    expect(result, isTrue);
  });

  testWidgets(
    'reopening fully confirmed checkout finalizes without asking for payment',
    (tester) async {
      final repo = _CheckoutFake();
      final attempt = await repo.begin(repo.quote, [
        PaymentInput(
          kind: PaymentKind.bankTransfer,
          applied: repo.quote.header.total,
        ),
      ]);
      await repo.confirmPayment('store', attempt.id, 0);
      bool? result;
      await _open(tester, repo, (value) => result = value);
      expect(repo.confirmations, 1);
      expect(repo.completions, 1);
      expect(result, isTrue);
      expect(find.byType(CheckoutDialog), findsNothing);
    },
  );
  testWidgets('sale detail renders historical products, cash and credit', (
    tester,
  ) async {
    final repository = _CheckoutFake();
    final quote = repository.quote;
    final currency = quote.header.currency;
    repository.sale = RecordedSale(
      id: 'sale',
      finalizedAtUtcMs: 1000,
      quote: quote,
      customer: (id: 'customer', name: 'Ana', credit: Money(500, currency)),
      payments: PaymentEngine.settle(Money(500, currency), [
        PaymentInput(
          kind: PaymentKind.cash,
          applied: Money(500, currency),
          received: Money(600, currency),
        ),
      ]),
    );
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Center(
            child: SaleDetailDialog(
              repository: repository,
              storeId: 'store',
              saleId: 'sale',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Coffee'), findsOneWidget);
    final list = find.byType(ListView);
    await tester.drag(list, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Product discounts'), findsNothing);
    expect(find.text('Promotion discount'), findsNothing);
    expect(find.text('Tax included in price'), findsNothing);
    expect(find.text('Tax added to price'), findsNothing);
    expect(find.text('Cash received'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Original amount on credit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
