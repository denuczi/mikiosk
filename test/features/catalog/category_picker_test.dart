import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kiosk_pos/app/widgets/category_picker_dialog.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('searches 500 categories without rendering 500 tiles', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(920, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final categories = List<ProductCategory>.generate(
      500,
      (index) =>
          ProductCategory(id: 'category-$index', name: 'Category $index'),
    );
    CategorySelection? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<CategorySelection>(
                  context: context,
                  builder: (context) => CategoryPickerDialog(
                    categories: categories,
                    selectedCategoryId: null,
                    forProduct: false,
                  ),
                );
              },
              child: const Text('Choose'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-picker-list')), findsOneWidget);
    // Off-screen options are built lazily, not as 500 tabs or menu entries.
    expect(find.byKey(const Key('category-option-category-499')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('category-picker-search')),
      'Category 499',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('category-option-category-499')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('category-option-category-499')));
    await tester.pumpAndSettle();
    expect(result?.categoryId, 'category-499');
    expect(tester.takeException(), isNull);
  });

  testWidgets('explicitly clearing a category differs from cancelling', (
    tester,
  ) async {
    final outcomes = <CategorySelection?>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final choice = await showDialog<CategorySelection>(
                  context: context,
                  builder: (context) => const CategoryPickerDialog(
                    categories: <ProductCategory>[],
                    selectedCategoryId: null,
                    forProduct: true,
                  ),
                );
                outcomes.add(choice);
              },
              child: const Text('Choose'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-option-all')));
    await tester.pumpAndSettle();
    expect(outcomes, hasLength(1));
    expect(outcomes.single, isNotNull);
    expect(outcomes.single!.categoryId, isNull);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(outcomes, hasLength(2));
    expect(outcomes.last, isNull);
    expect(tester.takeException(), isNull);
  });
}
