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
    await tester.enterText(field, '2.00');
    await tester.pump();
    await tester.ensureVisible(prepare);
    await tester.tap(prepare);
    await tester.pump();
    expect(submitted, isNull);
    expect(find.textContaining('Cash still needed'), findsOneWidget);
    await tester.ensureVisible(field);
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
}
