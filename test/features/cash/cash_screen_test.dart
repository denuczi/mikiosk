import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/cash/domain/cash_session.dart';
import 'package:mikiosk/features/cash/presentation/cash_screen.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

final class _Repository implements CashRepository {
  _Repository(this.currency);
  final Currency currency;
  CashSession? active;
  final closed = <CashSession>[];
  int openings = 0;
  bool pending = false;

  CashSession _session(Money amount, {Money? counted, String? note}) =>
      CashSession(
        id: openings,
        openedAt: 1000,
        opening: amount,
        cashSales: Money(0, currency),
        nonCashSales: Money(0, currency),
        creditSales: Money(0, currency),
        deposits: Money(0, currency),
        withdrawals: Money(0, currency),
        saleCount: 0,
        movementCount: 0,
        closedAt: counted == null ? null : 2000,
        counted: counted,
        closingNote: note,
      );

  @override
  Future<bool> hasPendingCheckout() async => pending;
  @override
  Future<Map<PaymentKind, Money>> paymentBreakdown(CashSession session) async =>
      {};
  @override
  Future<List<CashSale>> sales(CashSession session, {String? beforeId}) async =>
      [];
  @override
  Future<CashSession?> current() async => active;
  @override
  Future<List<CashSession>> history({int? beforeId}) async => closed;
  @override
  Future<List<CashMovement>> movements(
    CashSession session, {
    int? beforeId,
  }) async => [];
  @override
  Future<void> open(Money opening) async {
    openings++;
    active = _session(opening);
  }

  @override
  Future<void> close(CashSession session, Money counted, String note) async {
    if (counted != session.expected && note.trim().isEmpty) {
      throw const CashException(CashFailure.invalidReason);
    }
    closed.add(_session(session.opening, counted: counted, note: note));
    active = null;
  }

  @override
  Future<void> move(
    CashSession session,
    CashMovementKind kind,
    Money amount,
    String reason, {
    OperationApproval? approval,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  testWidgets(
    'drawer form validates, cancels and closes with a reason at narrow width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final repository = _Repository(currency);
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.25)),
            child: child!,
          ),
          home: Scaffold(
            body: CashScreen(repository: repository, currency: currency),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(const Key('cash-open')));
      await tap(find.byKey(const Key('cash-confirm')));
      expect(find.textContaining('valid amount'), findsOneWidget);
      await tap(find.text('Cancel'));
      expect(repository.openings, 0);
      await tap(find.byKey(const Key('cash-open')));
      await tester.enterText(find.byKey(const Key('cash-amount')), '10.00');
      await tap(find.byKey(const Key('cash-confirm')));
      expect(repository.active!.opening.minorUnits, 1000);
      await tap(find.byKey(const Key('cash-close')));
      await tester.enterText(find.byKey(const Key('cash-amount')), '9.00');
      await tap(find.byKey(const Key('cash-confirm')));
      expect(find.textContaining('valid reason'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('cash-reason')));
      await tester.enterText(
        find.byKey(const Key('cash-reason')),
        'Counted shortage',
      );
      await tap(find.byKey(const Key('cash-confirm')));
      expect(repository.active, isNull);
      expect(repository.closed.single.difference!.minorUnits, -100);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cash composition excludes other payments and pending actions stay disabled',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final repository = _Repository(currency)..pending = true;
      repository.active = CashSession(
        id: 2,
        openedAt: 1000,
        opening: Money(500000, currency),
        cashSales: Money(955900, currency),
        nonCashSales: Money(900000, currency),
        creditSales: Money(120000, currency),
        deposits: Money(0, currency),
        withdrawals: Money(302500, currency),
        saleCount: 3,
        movementCount: 1,
      );
      var visitedHistory = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.light(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CashScreen(
              repository: repository,
              currency: currency,
              onOpenHistory: () => visitedHistory = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('USD 11,534.00'), findsOneWidget);
      expect(find.text('Cash balance breakdown'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('cash-close')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const Key('cash-deposit')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const Key('cash-withdraw')))
            .onPressed,
        isNull,
      );
      final history = find.text('Sales history');
      await tester.ensureVisible(history);
      await tester.pumpAndSettle();
      await tester.tap(history);
      expect(visitedHistory, isTrue);
      final nonCash = find.text('Sales without cash');
      await tester.scrollUntilVisible(nonCash, 200);
      await tester.pumpAndSettle();
      expect(find.text('USD 9,000.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'history shows historical currency and reconciliation status at narrow width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 650));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final oldCurrency = Currency('ARS', 2);
      final repository = _Repository(currency);
      repository.closed.add(
        CashSession(
          id: 1,
          openedAt: 1000,
          closedAt: 2000,
          opening: Money(1000, oldCurrency),
          cashSales: Money(0, oldCurrency),
          nonCashSales: Money(0, oldCurrency),
          creditSales: Money(0, oldCurrency),
          deposits: Money(0, oldCurrency),
          withdrawals: Money(0, oldCurrency),
          counted: Money(900, oldCurrency),
          closingNote: 'Counted shortage',
          saleCount: 0,
          movementCount: 0,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: Scaffold(
            body: CashScreen(repository: repository, currency: currency),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('cash-history-1'));
      await tester.scrollUntilVisible(row, 180);
      await tester.pumpAndSettle();
      expect(find.text('Cash shortage'), findsOneWidget);
      expect(find.text('ARS 9.00'), findsOneWidget);
      expect(find.text('ARS -1.00'), findsOneWidget);
      await tester.ensureVisible(find.text('Cash shortage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cash shortage'));
      await tester.pumpAndSettle();
      expect(find.text('Session details #1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
