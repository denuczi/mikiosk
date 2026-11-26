import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';
import 'package:mikiosk/app/widgets/filters/history_filter_toolbar.dart';
import 'package:mikiosk/features/sales/presentation/widgets/sales_history_filters.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('history restores lightweight input after navigation', (
    tester,
  ) async {
    final state = HistoryFilterViewState();
    Widget screen() => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: SalesHistoryFilters(viewState: state, onChanged: (_) {}),
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('sales-history-search')),
      'abc',
    );
    await tester.tap(find.byKey(const Key('sales-history-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This week'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('abc'), findsOneWidget);
    expect(state.period, HistoryPeriod.thisWeek);
    expect(tester.takeException(), isNull);
  });
  testWidgets('history filter debounces search, combines dates and resets', (
    tester,
  ) async {
    final changes = <SaleHistoryFilter>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(body: SalesHistoryFilters(onChanged: changes.add)),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.byKey(const Key('sales-history-search'));
    await tester.enterText(search, 'ABC');
    await tester.pump(const Duration(milliseconds: 100));
    expect(changes, isEmpty);
    await tester.enterText(search, 'ABCD');
    await tester.pump(const Duration(milliseconds: 260));
    expect(changes.single.normalizedPrefix, 'abcd');
    await tester.tap(find.byKey(const Key('sales-history-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This week'));
    await tester.pumpAndSettle();
    expect(changes.last.normalizedPrefix, 'abcd');
    expect(changes.last.fromUtcMs, isNotNull);
    expect(changes.last.untilUtcMs, isNotNull);
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(changes.last.isFiltered, isFalse);
    await tester.enterText(search, 'abc');
    final count = changes.length;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
    expect(changes, hasLength(count));
    expect(tester.takeException(), isNull);
  });
}
