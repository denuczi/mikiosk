import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/customers/domain/customer.dart';
import 'package:mikiosk/features/customers/presentation/customer_detail_dialog.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'linked account entry opens the sale without exposing the raw ID',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final currency = Currency('USD', 2);
      final customer = Customer(
        id: 'customer',
        details: CustomerInput(name: 'Ana'),
        balance: Money(142000, currency),
        rowVersion: 2,
      );
      const saleId = '01a20da5-cff3-769d-899d-f4304678522f';
      String? openedSale;
      String? openedCustomer;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customerHistoryProvider.overrideWith(
              (ref, query) async => [
                CustomerAccountEntry(
                  kind: AccountEntryKind.debt,
                  amount: customer.balance,
                  balanceAfter: customer.balance,
                  createdAt: DateTime.utc(2026, 11, 24),
                  saleId: saleId,
                ),
              ],
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: Scaffold(
              body: Center(
                child: CustomerDetailDialog(
                  customer: customer,
                  onOpenSale: (context, id) async {
                    openedSale = id;
                  },
                  onOpenPurchases: (context, selected) async {
                    openedCustomer = selected.id;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(saleId), findsNothing);
      final viewSale = find.text('View sale');
      await tester.ensureVisible(viewSale);
      await tester.tap(viewSale);
      await tester.pumpAndSettle();
      expect(openedSale, saleId);
      final purchases = find.byKey(const Key('customer-view-purchases'));
      await tester.ensureVisible(purchases);
      await tester.tap(purchases);
      await tester.pumpAndSettle();
      expect(openedCustomer, customer.id);
      expect(find.byIcon(Icons.chevron_left), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
