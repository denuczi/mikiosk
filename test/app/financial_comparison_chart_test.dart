import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/widgets/charts/financial_bar_chart.dart';
import 'package:mikiosk/app/widgets/charts/financial_comparison_chart.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'signed comparisons remain readable in a narrow window with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FinancialComparisonChart(
                  points: [
                    FinancialBarPoint(
                      'Payments recorded',
                      Money(9000000000000000000, currency),
                    ),
                    FinancialBarPoint(
                      'Refunds in the selected period',
                      Money(-500, currency),
                    ),
                    FinancialBarPoint('No activity', Money(0, currency)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Payments recorded'), findsOneWidget);
      expect(find.text('Refunds in the selected period'), findsOneWidget);
      expect(find.text('No activity'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
