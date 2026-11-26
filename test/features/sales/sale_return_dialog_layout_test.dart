import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/domain/sale_quote.dart';
import 'package:mikiosk/features/sales/domain/sale_return.dart';
import 'package:mikiosk/features/sales/domain/sales_repository.dart';
import 'package:mikiosk/features/sales/presentation/widgets/sale_return_dialog.dart';
import 'package:mikiosk/features/sales/presentation/sale_return_selection.dart';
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

final class _ReturnFake implements SaleReturnRepository {
  _ReturnFake() {
    final quote = _quote();
    final sale = RecordedSale(
      id: 'sale',
      finalizedAtUtcMs: 1,
      quote: quote,
      payments: PaymentEngine.settle(quote.header.total, [
        PaymentInput(kind: PaymentKind.cash, applied: quote.header.total),
      ]),
    );
    state = SaleReturnState(sale, const {}, 0, 0, const []);
  }

  late final SaleReturnState state;
  PendingSaleReturn? attempt;
  int commits = 0;

  @override
  String newId() => 'return-id';

  @override
  Future<SaleReturnState> load(String saleId) async => state;

  @override
  Future<String?> pendingSaleId() async => attempt?.plan.saleId;

  @override
  Future<PendingSaleReturn?> pending(String saleId) async => attempt;

  @override
  Future<SaleReturnPlan> preview(
    String saleId,
    SaleReturnKind kind,
    List<ReturnSelection> selections,
  ) async {
    final total = state.sale.quote.header.total;
    return SaleReturnPlan(
      saleId: saleId,
      kind: kind,
      currency: total.currency,
      selections: selections,
      lines: [
        (
          position: 0,
          quantity: 1,
          restocked: 1,
          netMinor: total.minorUnits,
          taxMinor: 0,
          recoveredCostMinor: null,
        ),
      ],
      tenders: [(position: 0, kind: PaymentKind.cash, minor: total.minorUnits)],
      total: total,
      previousCount: 0,
      cashSessionId: 2,
      signature: 'signature',
    );
  }

  @override
  Future<PendingSaleReturn> prepare(
    SaleReturnPlan expected,
    String id,
    String reason, {
    OperationApproval? approval,
  }) async {
    final pending = PendingSaleReturn(id, expected, reason, false);
    attempt = pending;
    return pending;
  }

  @override
  Future<void> abandon(String id, {required bool noRefundMade}) async {
    expect(noRefundMade, isTrue);
    attempt = null;
  }

  @override
  Future<void> commit(
    SaleReturnPlan expected,
    String id,
    String reason, {
    required bool confirmed,
  }) async {
    expect(confirmed, isTrue);
    expect(attempt?.id, id);
    commits++;
    attempt = null;
  }
}

Future<void> _open(
  WidgetTester tester,
  _ReturnFake repository,
  Size size,
  double scale, {
  bool dark = false,
  PendingSaleReturn? attempt,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: dark ? PosPalette.dark() : ThemeData(useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (context) => SaleReturnDialog(
                repository: repository,
                state: repository.state,
                kind: SaleReturnKind.refund,
                attempt: attempt,
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  final scrollable = find
      .descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(target, 120, scrollable: scrollable);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'return selection requires valid quantity, stock destination and cash cap',
    () {
      final selection = SaleReturnSelection(
        _ReturnFake().state,
        cancellation: false,
      );
      expect(selection.totalMinor(), isNull);
      selection.setSelected(0, true);
      expect(selection.totalMinor(), 1000);
      expect(
        selection.validatedSelections,
        throwsA(
          isA<SaleReturnException>().having(
            (e) => e.reason,
            'reason',
            SaleReturnFailure.invalidSelection,
          ),
        ),
      );
      selection.restockSelected(false);
      expect(
        () => selection.validatedSelections(maximumRefundMinor: 999),
        throwsA(
          isA<SaleReturnException>().having(
            (e) => e.reason,
            'reason',
            SaleReturnFailure.insufficientCash,
          ),
        ),
      );
      expect(selection.validatedSelections(maximumRefundMinor: 1000), [
        (position: 0, quantity: 1, restock: false),
      ]);
      for (final quantity in ['0', '2', 'invalid']) {
        selection.setQuantity(0, quantity);
        expect(selection.totalMinor(), isNull);
      }
      selection.setQuantity(0, '1');
      expect(selection.totalMinor(), 1000);
      selection.selectAll(false);
      expect(selection.totalMinor(), isNull);
    },
  );

  test('cancellation selects only quantities still eligible for return', () {
    final original = _ReturnFake().state;
    final returned = SaleReturnState(
      original.sale,
      {0: (quantity: 1, restocked: 1)},
      1,
      1000,
      const [],
    );
    final selection = SaleReturnSelection(returned, cancellation: true);
    expect(selection.hasSelection, isFalse);
    selection.setSelected(0, true);
    expect(selection.hasSelection, isFalse);
    final available = SaleReturnSelection(original, cancellation: true);
    expect(available.hasSelection, isTrue);
    expect(available.totalMinor(), 1000);
  });

  testWidgets('review keeps the prepare action visible and requires a reason', (
    tester,
  ) async {
    final repository = _ReturnFake();
    await _open(tester, repository, const Size(960, 690), 1);
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restock selected'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Review refund'));
    await tester.pumpAndSettle();
    expect(find.text('Refund methods'), findsOneWidget);
    final prepare = find.widgetWithText(FilledButton, 'Prepare refund');
    expect(tester.widget<FilledButton>(prepare).onPressed, isNull);
    final reason = find.byType(TextField);
    await _reveal(tester, reason);
    await tester.enterText(reason, 'Customer returned product');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(prepare).onPressed, isNotNull);
    expect(tester.getRect(prepare).bottom, lessThan(690));
    await tester.tap(prepare);
    await tester.pumpAndSettle();
    expect(repository.attempt, isNotNull);
    expect(repository.commits, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'prepared refund remains reachable at narrow height with enlarged text and dark theme',
    (tester) async {
      final repository = _ReturnFake();
      final plan = await repository.preview('sale', SaleReturnKind.refund, [
        (position: 0, quantity: 1, restock: true),
      ]);
      final attempt = await repository.prepare(
        plan,
        'return-id',
        'Customer returned product',
      );
      await _open(
        tester,
        repository,
        const Size(390, 430),
        1.5,
        dark: true,
        attempt: attempt,
      );
      final confirmation = find.byType(CheckboxListTile);
      await _reveal(tester, confirmation);
      await tester.tap(confirmation);
      await tester.pumpAndSettle();
      final commit = find.widgetWithText(FilledButton, 'Record return');
      await _reveal(tester, commit);
      await tester.tap(commit);
      await tester.pumpAndSettle();
      expect(repository.commits, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
