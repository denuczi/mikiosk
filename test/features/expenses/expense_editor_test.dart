import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/expenses/domain/expense.dart';
import 'package:mikiosk/features/expenses/presentation/expense_editor.dart';
import 'package:mikiosk/features/expenses/presentation/expenses_screen.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

final class _Repository implements ExpenseRepository {
  ExpenseInput? saved;
  final rows = <ExpenseCategory>[const ExpenseCategory(1, 'Rent', false)];
  final usd = Currency('USD', 2);
  ExpenseFilter? lastFilter;
  ExpenseTrendPeriod? lastPeriod;
  @override
  String newId() => '59f819be-b15b-4717-b4b3-a09af110feba';
  @override
  Future<void> record(ExpenseInput input) async {
    saved = input;
  }

  @override
  Future<List<ExpenseCategory>> categories() async =>
      List<ExpenseCategory>.of(rows);
  @override
  Future<void> createCategory(
    String name, {
    ExpenseNature nature = ExpenseNature.unclassified,
  }) async {
    rows.add(ExpenseCategory(rows.length + 1, name, false, nature: nature));
  }

  @override
  Future<void> updateCategory(
    ExpenseCategory category,
    String name,
    ExpenseNature nature,
  ) async {}
  @override
  Future<void> deleteCategory(ExpenseCategory category) async {
    rows.remove(category);
  }

  @override
  Future<void> setCategoryArchived(
    ExpenseCategory category,
    bool archived,
  ) async {}
  @override
  Future<ExpenseCashContext> cashContext() async =>
      const ExpenseCashContext(null, null, false);
  @override
  Future<List<Expense>> history({
    int? before,
    ExpenseFilter filter = const ExpenseFilter(),
  }) async {
    lastFilter = filter;
    return [];
  }

  @override
  Future<List<Currency>> currencies() async => [usd];
  @override
  Future<ExpenseSummary> summary(ExpenseFilter filter) async => ExpenseSummary(
    gross: Money(1250, usd),
    refunds: Money(250, usd),
    cashGross: Money(0, usd),
    count: 2,
    categories: [],
  );
  @override
  Future<List<ExpenseBucket>> trend(
    Currency currency,
    ExpenseTrendPeriod period,
  ) async {
    lastPeriod = period;
    final now = DateTime.now();
    return [
      ExpenseBucket(
        DateTime(now.year, now.month - 1),
        DateTime(now.year, now.month),
        Money(-250, usd),
      ),
      ExpenseBucket(
        DateTime(now.year, now.month),
        DateTime(now.year, now.month + 1),
        Money(1250, usd),
      ),
    ];
  }

  @override
  Future<void> reverse(
    Expense original,
    String id,
    String reason,
    int? cashSessionId,
  ) async {}
}

void main() {
  testWidgets(
    'expense editor validates and blocks cash without a session at narrow width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _Repository();
      final currency = Currency('USD', 2);
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => ExpenseEditor(
                    repository: repository,
                    currency: currency,
                    categories: const [ExpenseCategory(1, 'Rent', false)],
                    cash: const ExpenseCashContext(null, null, false),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Open editor'));
      await tap(find.byKey(const Key('expense-confirm')));
      expect(
        find.text('Complete the required fields with valid values.'),
        findsOneWidget,
      );
      await tap(find.byKey(const Key('expense-category')));
      await tap(find.text('Rent').last);
      await tester.ensureVisible(find.byKey(const Key('expense-amount')));
      await tester.enterText(find.byKey(const Key('expense-amount')), '12.50');
      await tap(find.byKey(const Key('expense-payment')));
      await tap(find.text('Cash').last);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('expense-confirm')))
            .onPressed,
        isNull,
      );
      await tap(find.byKey(const Key('expense-payment')));
      await tap(find.text('Bank transfer').last);
      await tester.ensureVisible(find.byKey(const Key('expense-description')));
      await tester.enterText(
        find.byKey(const Key('expense-description')),
        'Rent paid',
      );
      await tap(find.byKey(const Key('expense-confirm')));
      expect(repository.saved?.amount, Money(1250, currency));
      expect(repository.saved?.payment, PaymentKind.bankTransfer);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'dashboard keeps search state, renders net totals and changes chart period',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _Repository();
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ExpensesScreen(
              repository: repository,
              currency: repository.usd,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('USD 10.00'), findsOneWidget);
      final search = find.byKey(const Key('expense-history-search'));
      await tester.enterText(search, 'rent');
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(repository.lastFilter?.search, 'rent');
      expect(tester.widget<TextField>(search).controller?.text, 'rent');
      final chartPeriod = find.byKey(
        const ValueKey(ExpenseTrendPeriod.threeMonths),
      );
      await tester.ensureVisible(chartPeriod);
      await tester.tap(chartPeriod);
      await tester.pumpAndSettle();
      expect(repository.lastPeriod, ExpenseTrendPeriod.threeMonths);
      expect(repository.lastFilter?.search, 'rent');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('new expense remains accessible when no categories exist', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 560));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Repository()..rows.clear();
    await tester.pumpWidget(
      MaterialApp(
        theme: PosPalette.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ExpensesScreen(
            repository: repository,
            currency: repository.usd,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final create = find.byKey(const Key('expense-new'));
    expect(tester.widget<FilledButton>(create).onPressed, isNotNull);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expense-category')), findsOneWidget);
    final amount = find.byKey(const Key('expense-amount'));
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '12.50');
    final manage = find.byKey(const Key('expense-inline-categories'));
    await tester.ensureVisible(manage);
    await tester.tap(manage);
    await tester.pumpAndSettle();
    final name = find.byKey(const Key('expense-category-name'));
    await tester.ensureVisible(name);
    await tester.enterText(name, 'Transport');
    final add = find.byKey(const Key('expense-category-add'));
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(repository.rows.single.name, 'Transport');
    await tester.tap(find.widgetWithText(TextButton, 'Close').last);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(amount).controller?.text, '12.50');
    expect(find.text('Transport'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
