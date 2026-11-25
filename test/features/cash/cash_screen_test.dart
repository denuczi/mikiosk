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
  Future<bool> hasPendingCheckout() async => false;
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
    String reason,
  ) async {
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
}
