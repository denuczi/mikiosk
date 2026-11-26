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

  testWidgets('chart storage does not overwrite the enclosing scroll offset', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final bucket = PageStorageBucket();
    final outer = ScrollController();
    addTearDown(outer.dispose);

    Widget screen(int count) => MaterialApp(
      home: Scaffold(
        body: PageStorage(
          bucket: bucket,
          child: ListView(
            key: const PageStorageKey<String>('test-page-scroll'),
            controller: outer,
            children: [
              const SizedBox(height: 80),
              if (count > 0)
                FinancialBarChart(
                  key: ValueKey(count),
                  points: [
                    for (var i = 0; i < count; i++)
                      FinancialBarPoint('Month ${i + 1}', Money(100, usd)),
                  ],
                  valuesLabel: 'Exact values',
                ),
              const SizedBox(height: 800),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(screen(12));
    await tester.pumpAndSettle();
    outer.jumpTo(48);
    await tester.pumpAndSettle();

    // Changing the period can remount the chart after the page saves its
    // vertical offset. The old implementation read that double as a bool.
    await tester.pumpWidget(screen(18));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final horizontal = find.descendant(
      of: find.byType(FinancialBarChart),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(horizontal).position;
    expect(position.pixels, 0);
    position.jumpTo(60);
    await tester.pumpAndSettle();
    expect(outer.offset, 48);
    final page = find.byKey(const PageStorageKey<String>('test-page-scroll'));
    expect(bucket.readState(tester.element(page)), 48.0);

    await tester.tap(find.text('Exact values'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(bucket.readState(tester.element(page)), isA<double>());
    expect(
      bucket.readState(tester.element(find.byType(ExpansionTile))),
      isTrue,
    );

    // Verify independent restoration after the chart is unmounted.
    await tester.pumpWidget(screen(0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(screen(18));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.state<ScrollableState>(horizontal).position.pixels, 60);
    expect(
      find.descendant(
        of: find.byType(ExpansionTile),
        matching: find.text('Month 18'),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
