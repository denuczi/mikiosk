import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/catalog/presentation/widgets/product_selection_bar.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  final page = CatalogPage(
    items: [
      CatalogItem(
        id: 'product-a',
        name: 'Rice',
        price: Money(100, Currency('USD', 2)),
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
        stockSteps: 3,
      ),
      CatalogItem(
        id: 'product-b',
        name: 'Milk',
        price: Money(200, Currency('USD', 2)),
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
        stockSteps: 3,
      ),
    ],
    total: 80,
    revision: 1,
  );

  testWidgets('selection controls expose their scope and partial state', (
    tester,
  ) async {
    var selected = 0;
    var all = false;
    var deletes = 0;
    var busy = false;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return ProductSelectionBar(
                    page: page,
                    selectedCount: selected,
                    allSelected: all,
                    pageSelected: selected == page.items.length,
                    busy: busy,
                    onTogglePage: () => setState(() {
                      selected = selected == 2 || all ? 0 : 2;
                      all = false;
                    }),
                    onSelectAll: () => setState(() {
                      selected = page.total;
                      all = true;
                    }),
                    onClear: () => setState(() {
                      selected = 0;
                      all = false;
                    }),
                    onDelete: () => deletes++,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final master = find.byKey(const Key('select-product-page'));
    final delete = find.byKey(const Key('archive-selected-products'));
    final selectAll = find.byKey(const Key('select-all-matching-products'));
    expect(tester.widget<Checkbox>(master).value, false);
    expect(delete, findsNothing);
    expect(selectAll, findsNothing);
    update(() => selected = 1);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(master).value, isNull);
    expect(selectAll, findsNothing);
    await tester.tap(master);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(master).value, true);
    expect(selectAll, findsOneWidget);
    await tester.tap(selectAll);
    await tester.pumpAndSettle();
    expect(find.text('80 products selected'), findsOneWidget);
    expect(selectAll, findsNothing);
    update(() => busy = true);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(master).onChanged, isNull);
    expect(tester.widget<TextButton>(delete).onPressed, isNull);
    update(() => busy = false);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    expect(deletes, 1);
    await tester.tap(find.byKey(const Key('clear-product-selection')));
    await tester.pumpAndSettle();
    expect(delete, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
