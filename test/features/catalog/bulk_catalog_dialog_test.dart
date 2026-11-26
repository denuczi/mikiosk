import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/bulk_catalog.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/catalog/presentation/bulk_catalog_dialog.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

final class _Repository implements BulkCatalogRepository {
  @override
  final currency = Currency('USD', 2);
  int previews = 0;
  int writes = 0;

  @override
  Future<BulkPricePlan> previewPrices(
    String? categoryId,
    BulkPriceRule rule,
  ) async {
    previews++;
    final item = CatalogItem(
      id: 'test',
      name: 'Coffee',
      price: Money(450, currency),
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
    );
    return BulkPricePlan(1, [BulkPriceLine(item, rule.apply(item.price))]);
  }

  @override
  Future<int> applyPrices(BulkPricePlan plan) async {
    writes++;
    return plan.lines.length;
  }

  @override
  Future<BulkImportPlan> previewImport(List<ImportProductRow> rows) =>
      throw UnimplementedError();

  @override
  Future<int> applyImport(BulkImportPlan plan) => throw UnimplementedError();
}

void main() {
  testWidgets(
    'price preview is read-only and editing invalidates confirmation',
    (tester) async {
      final repository = _Repository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bulkCatalogRepositoryProvider.overrideWith(
              (ref) async => repository,
            ),
            catalogCategoriesProvider.overrideWith(
              (ref) => Stream.value(const <ProductCategory>[]),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<int>(
                    context: context,
                    builder: (context) =>
                        const BulkCatalogDialog(importing: false),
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
      final confirm = find.widgetWithText(FilledButton, 'Confirm changes');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '10');
      await tester.tap(find.byKey(const Key('bulk-price-preview')));
      await tester.pumpAndSettle();
      expect(repository.previews, 1);
      expect(repository.writes, 0);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.enterText(find.byType(TextField), '20');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.tap(find.byKey(const Key('bulk-price-preview')));
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(repository.writes, 1);
      expect(find.byType(BulkCatalogDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
