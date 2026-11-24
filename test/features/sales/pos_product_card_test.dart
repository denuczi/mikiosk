import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/app/widgets/product_image_view.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/data/product_image_store.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/sales/presentation/widgets/pos_product_card.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  final currency = Currency('USD', 2);

  CatalogItem item(String id, {String? imagePath, int stock = 100}) =>
      CatalogItem(
        stockSteps: stock,
        id: id,
        name: 'Long product name for the checkout catalog',
        price: Money(123456, currency),
        categoryId: 'category',
        barcode: '001212',
        isActive: true,
        rowVersion: 1,
        imagePath: imagePath,
      );

  for (final scale in [1.0, 1.6]) {
    testWidgets('optional image and aligned actions at scale $scale', (
      tester,
    ) async {
      var adds = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            // A deliberately invalid reference exercises the empty fallback
            // without opening a database or invoking platform filesystem APIs.
            productImageStoreProvider.overrideWith(
              (ref) async =>
                  ProductImageStore(baseDirectory: Directory.systemTemp),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => Align(
                  alignment: Alignment.topLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 280,
                        height: PosProductCard.extent(context),
                        child: PosProductCard(
                          key: const Key('with-photo'),
                          item: item('photo', imagePath: 'invalid-reference'),
                          categoryName: 'Groceries',
                          onAdd: () => adds++,
                        ),
                      ),
                      SizedBox(
                        width: 280,
                        height: PosProductCard.extent(context),
                        child: PosProductCard(
                          key: const Key('without-photo'),
                          item: item('plain'),
                          categoryName: 'Groceries',
                          onAdd: () => adds++,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final image = find.byKey(const Key('pos-product-image-photo'));
      expect(tester.getSize(image).width, greaterThan(100));
      expect(tester.getSize(image).height, greaterThan(90));
      expect(tester.widget<ProductImageView>(image).showPlaceholder, isFalse);
      expect(
        find.descendant(
          of: find.byKey(const Key('without-photo')),
          matching: find.byType(ProductImageView),
        ),
        findsNothing,
      );
      expect(find.text('#001212'), findsNWidgets(2));
      expect(find.text('Stock: 100'), findsNWidgets(2));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip &&
              widget.message == 'Long product name for the checkout catalog',
        ),
        findsNWidgets(2),
      );
      final photoAction = find.byKey(const Key('add-photo'));
      final plainAction = find.byKey(const Key('add-plain'));
      expect(
        tester.getCenter(photoAction).dy,
        tester.getCenter(plainAction).dy,
      );
      await tester.tap(photoAction);
      await tester.pump();
      expect(adds, 1);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('out-of-stock card cannot add to cart', (tester) async {
    var added = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: SizedBox(
                width: 280,
                height: PosProductCard.extent(context),
                child: PosProductCard(
                  item: item('empty', stock: 0),
                  categoryName: 'Groceries',
                  onAdd: () => added = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Out of stock'), findsOneWidget);
    final add = find.byKey(const Key('add-empty'));
    expect(tester.widget<IconButton>(add).onPressed, isNull);
    await tester.tap(find.byType(PosProductCard));
    expect(added, isFalse);
    expect(tester.takeException(), isNull);
  });
}
