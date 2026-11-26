import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/widgets/charts/financial_bar_chart.dart';
import 'package:mikiosk/app/widgets/filters/history_filter_toolbar.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/reports/domain/business_report.dart';
import 'package:mikiosk/features/reports/presentation/business_reports_screen.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

final class _Reports implements BusinessReportRepository {
  _Reports(this.currency);
  final Currency currency;
  int loads = 0;
  final requests = <ReportRequest>[];
  Money money(int minor) => Money(minor, currency);
  @override
  Future<List<Currency>> currencies({ReportRequest? request}) async => [
    currency,
  ];
  @override
  Future<BusinessReport> load(
    Currency currency,
    HistoryDateBounds bounds, {
    ReportRequest? request,
    bool reuseCurrentAssets = false,
  }) async {
    loads++;
    if (request != null) {
      requests.add(request);
    }
    return BusinessReport(
      SalesReport(
        gross: money(5000),
        discounts: money(0),
        invoiced: money(5000),
        refunded: money(1000),
        tax: money(0),
        knownCost: money(2000),
        missingCosts: 0,
        count: 4,
        returnCount: 1,
        credit: money(0),
        payments: const {},
      ),
      ExpenseReport(money(500), money(0), money(0), money(0), money(0), 0),
      InventoryReport(money(200000), money(100000), 4, 0, 0, 0),
      [ReceivableReport(money(15000), 4, 2)],
      CashReport(money(1000), money(0), money(0), money(0), money(0), 0, null),
      const [],
      const [],
      DateTime(2026, 11, 25),
    );
  }

  @override
  Future<List<ReportBucket>> trend(
    Currency currency,
    ReportTrend period, {
    ReportRequest? request,
  }) async => [
    ReportBucket(
      DateTime(2026, 11),
      DateTime(2026, 12),
      money(4000),
      money(500),
    ),
  ];
  @override
  Future<List<SalesReport>> history(
    SaleHistoryFilter filter, {
    String? customerId,
    ReportRequest? request,
  }) async => [];
}

void main() {
  testWidgets(
    'reports show current inventory and debt without overflowing a narrow window',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(440, 650));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final repo = _Reports(currency);
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BusinessReportsScreen(
              repository: repo,
              currency: currency,
              onOpenHistory: () {},
              onOpenInventory: () {},
              onOpenCustomers: () {
                opened = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Inventory and receivables'));
      await tester.pumpAndSettle();
      expect(repo.loads, 1);
      expect(find.text('Value at current list prices'), findsOneWidget);
      final customers = find.text('Customers');
      await tester.ensureVisible(customers);
      await tester.pumpAndSettle();
      expect(customers.hitTestable(), findsOneWidget);
      await tester.tap(customers);
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overview switches to local expense trend without loading the report again',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final repo = _Reports(currency);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BusinessReportsScreen(
              repository: repo,
              currency: currency,
              onOpenHistory: () {},
              onOpenInventory: () {},
              onOpenCustomers: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final chart = find.byType(FinancialBarChart);
      expect(
        tester.widget<FinancialBarChart>(chart).points.single.amount,
        Money(4000, currency),
      );
      final expenses = find.byKey(const Key('reports-trend-expenses'));
      await tester.ensureVisible(expenses);
      await tester.pumpAndSettle();
      expect(expenses.hitTestable(), findsOneWidget);
      await tester.tap(expenses);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FinancialBarChart>(chart).points.single.amount,
        Money(500, currency),
      );
      expect(repo.loads, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'changing filters and leaving reports cancels only obsolete requests',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final repo = _Reports(currency);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BusinessReportsScreen(
              repository: repo,
              currency: currency,
              onOpenHistory: () {},
              onOpenInventory: () {},
              onOpenCustomers: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final first = repo.requests.single;
      final toolbar = tester.state<HistoryFilterToolbarState>(
        find.byType(HistoryFilterToolbar),
      );
      toolbar.selectRange(DateTime(2025, 1, 1), DateTime(2025, 1, 31));
      toolbar.selectRange(DateTime(2025, 2, 1), DateTime(2025, 2, 28));
      await tester.pumpAndSettle();
      expect(repo.requests, hasLength(3));
      expect(first.check, throwsA(isA<ReportRequestCancelled>()));
      expect(repo.requests[1].check, throwsA(isA<ReportRequestCancelled>()));
      expect(repo.requests.last.check, returnsNormally);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(repo.requests.last.check, throwsA(isA<ReportRequestCancelled>()));
    },
  );

  testWidgets('report breakdown and chart keep independent page storage', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final currency = Currency('USD', 2);
    final repo = _Reports(currency);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BusinessReportsScreen(
            repository: repo,
            currency: currency,
            onOpenHistory: () {},
            onOpenInventory: () {},
            onOpenCustomers: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final sales = find.widgetWithText(ChoiceChip, 'Sales and profitability');
    await tester.tap(sales);
    await tester.pumpAndSettle();
    final chartValues = find.descendant(
      of: find.byType(FinancialBarChart),
      matching: find.byType(ExpansionTile),
    );
    final breakdown = find.widgetWithText(
      ExpansionTile,
      'View calculation breakdown',
    );
    await tester.ensureVisible(breakdown);
    await tester.pumpAndSettle();
    await tester.tap(breakdown);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final breakdownContext = tester.element(breakdown);
    final bucket = PageStorage.of(breakdownContext);
    expect(bucket.readState(breakdownContext), isTrue);
    await tester.ensureVisible(chartValues);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(bucket.readState(tester.element(chartValues)), isNull);
    expect(bucket.readState(breakdownContext), isTrue);
  });
}
