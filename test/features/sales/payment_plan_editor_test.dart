import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/presentation/widgets/payment_plan_editor.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('cash validates tender and shows exact change', (tester) async {
    final total = Money(375, Currency('USD', 2));
    List<PaymentInput>? submitted;
    await tester.binding.setSurfaceSize(const Size(800, 800));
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
          body: SingleChildScrollView(
            child: PaymentPlanEditor(
              total: total,
              busy: false,
              onPrepare: (inputs) => submitted = inputs,
            ),
          ),
        ),
      ),
    );
    final field = find.byKey(const ValueKey('payment-received-0-0'));
    final prepare = find.byKey(const Key('checkout-prepare'));
    expect(find.byKey(const Key('payment-cash-balance')), findsNothing);
    await tester.enterText(field, '2.00');
    await tester.pump();
    await tester.ensureVisible(prepare);
    await tester.tap(prepare);
    await tester.pump();
    expect(submitted, isNull);
    expect(find.textContaining('Cash still needed'), findsOneWidget);
    await tester.ensureVisible(field);
    await tester.enterText(field, '3.75');
    await tester.pump();
    expect(find.text('Exact payment'), findsOneWidget);
    await tester.enterText(field, '10.00');
    await tester.pump();
    expect(find.text('Change: \$ 6.25'), findsOneWidget);
    await tester.ensureVisible(prepare);
    await tester.tap(prepare);
    await tester.pump();
    expect(
      PaymentEngine.settle(total, submitted!).single.change.minorUnits,
      625,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('single payment covers total; allocation only in split mode', (
    tester,
  ) async {
    final total = Money(127050, Currency('PYG', 0));
    List<PaymentInput>? submitted;
    await tester.binding.setSurfaceSize(const Size(800, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaymentPlanEditor(
              total: total,
              busy: false,
              onPrepare: (inputs) => submitted = inputs,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('payment-applied-0')), findsNothing);
    final cashField = find.byKey(const ValueKey('payment-received-0-0'));
    await tester.enterText(cashField, '130.000');
    await tester.pump();
    expect(find.text('Cambio: ₲ 2.950'), findsOneWidget);
    final debit = find.byKey(const ValueKey('payment-method-debitCard'));
    await tester.ensureVisible(debit);
    await tester.tap(debit);
    await tester.pumpAndSettle();
    expect(cashField, findsNothing);
    expect(find.byKey(const Key('payment-cash-balance')), findsNothing);
    final prepare = find.byKey(const Key('checkout-prepare'));
    await tester.ensureVisible(prepare);
    await tester.tap(prepare);
    await tester.pump();
    expect(submitted!.single.applied, total);
    expect(submitted!.single.kind, PaymentKind.debitCard);
    final split = find.byKey(const Key('payment-split'));
    await tester.ensureVisible(split);
    await tester.tap(split);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('payment-applied-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('payment-applied-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'cash shortage offers explicit credit without recording unpaid money',
    (tester) async {
      final total = Money(1000, Currency('USD', 2));
      List<PaymentInput>? submitted;
      Money? outstanding;
      await tester.binding.setSurfaceSize(const Size(800, 900));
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
            body: SingleChildScrollView(
              child: PaymentPlanEditor(
                total: total,
                busy: false,
                hasCustomer: true,
                onPrepare: (_) =>
                    fail('Underpayment must not use normal checkout'),
                onCredit: (inputs, debt) {
                  submitted = inputs;
                  outstanding = debt;
                },
              ),
            ),
          ),
        ),
      );
      final field = find.byKey(const ValueKey('payment-received-0-0'));
      final credit = find.byKey(const Key('checkout-credit'));
      expect(credit, findsNothing);
      await tester.enterText(field, '3.00');
      await tester.pump();
      await tester.ensureVisible(credit);
      await tester.tap(credit);
      expect(outstanding, Money(700, total.currency));
      expect(submitted!.single.applied, Money(300, total.currency));
      expect(submitted!.single.received, Money(300, total.currency));
      await tester.ensureVisible(field);
      await tester.enterText(field, '0');
      await tester.pump();
      await tester.ensureVisible(credit);
      await tester.tap(credit);
      expect(outstanding, total);
      expect(submitted, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
