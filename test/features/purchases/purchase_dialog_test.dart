import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/purchases/domain/purchase.dart';
import 'package:mikiosk/features/purchases/presentation/purchase_dialog.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

import '../../support/catalog_page_fixture.dart';

final class _Repository implements PurchaseRepository {
  PurchaseDraft? received;
  @override
  Future<void> receive(PurchaseDraft draft) async {
    received = draft;
  }

  @override
  Future<List<Supplier>> suppliers({
    required String search,
    required int offset,
    required bool archived,
  }) async => [];
  @override
  Future<void> saveSupplier(Supplier supplier) async {}
  @override
  Future<void> setArchived(Supplier supplier, bool archived) async {}
  @override
  Future<List<PurchaseRecord>> history({required int offset}) async => [];
  @override
  Future<List<ReceivedLine>> details(String id) async => [];
}

void main() {
  testWidgets('receiving a product records entered quantity and unit cost', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1264, 678));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final currency = Currency('USD', 2);
    final coffee = CatalogItem(
      id: 'coffee',
      name: 'Coffee',
      price: Money(350, currency),
      cost: Money(100, currency),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
    );
    final repository = _Repository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogPageProvider.overrideWith(
            (ref, query) => fixturePage([coffee], query),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => PurchaseDialog(
                    supplier: const Supplier(
                      id: 'supplier',
                      name: 'Supplier',
                      contact: '',
                      reference: '',
                      revision: 1,
                    ),
                    repository: repository,
                    currency: currency,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('purchase-pick-coffee')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('purchase-line-quantity')),
      '12',
    );
    await tester.enterText(find.byKey(const Key('purchase-line-cost')), '1.25');
    await tester.tap(find.byKey(const Key('purchase-line-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Quantity: 12'), findsOneWidget);
    expect(repository.received, isNull);
    await tester.tap(find.text('Add to stock'));
    await tester.pumpAndSettle();
    expect(repository.received?.lines.single.quantity.steps, 12);
    expect(repository.received?.lines.single.cost.minorUnits, 125);
    expect(repository.received?.total.minorUnits, 1500);
    expect(tester.takeException(), isNull);
  });
}
