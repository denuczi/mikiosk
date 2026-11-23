import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kiosk_pos/app/providers.dart';
import 'package:kiosk_pos/features/catalog/domain/catalog_models.dart';
import 'package:kiosk_pos/features/catalog/presentation/category_management_screen.dart';
import 'package:kiosk_pos/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('category administration searches a list of 500 without tabs', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(920, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final categories = List<ProductCategory>.generate(
      500,
      (index) =>
          ProductCategory(id: 'category-$index', name: 'Category $index'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogCategoryCountsProvider.overrideWith(
            (ref) => Stream.value(<String, int>{}),
          ),
          catalogCategoriesProvider.overrideWith(
            (ref) => Stream.value(categories),
          ),
          catalogItemsProvider.overrideWith(
            (ref) => Stream.value(<CatalogItem>[]),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: CategoryManagementScreen(onBack: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-add')), findsOneWidget);
    final search = find.byKey(const Key('category-management-search'));
    final create = find.byKey(const Key('category-add'));
    expect(
      tester.getTopLeft(create).dx,
      greaterThan(tester.getTopRight(search).dx),
    );
    expect(
      (tester.getCenter(create).dy - tester.getCenter(search).dy).abs(),
      lessThan(2),
    );
    expect(find.byKey(const Key('category-management-list')), findsOneWidget);
    expect(
      find.byKey(const Key('category-management-category-499')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const Key('category-management-search')),
      'Category 499',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('category-management-category-499')),
      findsOneWidget,
    );
    await tester.binding.setSurfaceSize(const Size(430, 900));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const Key('category-management-search')),
          )
          .controller
          ?.text,
      'Category 499',
    );
    expect(
      find.byKey(const Key('category-management-category-499')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('category-edit-category-499')));
    await tester.pumpAndSettle();
    expect(find.text('Edit category'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('category toolbar stacks safely on narrow windows', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogCategoryCountsProvider.overrideWith(
            (ref) => Stream.value(<String, int>{}),
          ),
          catalogCategoriesProvider.overrideWith(
            (ref) => Stream.value(<ProductCategory>[]),
          ),
          catalogItemsProvider.overrideWith(
            (ref) => Stream.value(<CatalogItem>[]),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: CategoryManagementScreen(onBack: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.byKey(const Key('category-management-search'));
    final create = find.byKey(const Key('category-add'));
    expect(
      tester.getTopLeft(create).dy,
      greaterThan(tester.getBottomLeft(search).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
