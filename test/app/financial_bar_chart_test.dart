import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/widgets/charts/financial_bar_chart.dart';
import 'package:mikiosk/core/domain/money.dart';

void main() {
  final usd = Currency('USD', 2);
  final points = [
    for (final label in [
      'dic 25',
      'ene 26',
      'feb 26',
      'mar 26',
      'abr 26',
      'may 26',
      'jun 26',
      'jul 26',
      'ago 26',
      'sept 26',
      'oct 26',
      'nov 26',
    ])
      FinancialBarPoint(label, Money(label == 'nov 26' ? 2000000 : 0, usd)),
  ];

  testWidgets(
    'annual chart fits the viewport and keeps the newest period visible',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final width in [720.0, 360.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: FinancialBarChart(
                    points: points,
                    valuesLabel: 'Exact values',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final chart = find.byType(BarChart);
        final data = tester.widget<BarChart>(chart).data;
        expect(data.barGroups, hasLength(12));
        expect(data.barGroups.last.barRods.single.toY, 20000);
        expect(tester.getSize(chart).width, lessThanOrEqualTo(width));
        final lastLabel = find.text('nov 26');
        expect(lastLabel, findsOneWidget);
        expect(
          tester.getRect(lastLabel).right,
          lessThanOrEqualTo(tester.getRect(chart).right + 1),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
