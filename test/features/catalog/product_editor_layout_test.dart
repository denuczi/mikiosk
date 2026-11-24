import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/catalog/presentation/product_editor_dialog.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  final currency = Currency('ARS', 2);
  final pack = CountryPack(
    id: 'generic',
    version: 1,
    locale: 'es',
    currency: currency,
    cashRoundingMinorUnits: 1,
    fiscalMode: 'non_fiscal',
  );
  final existing = CatalogItem(
    id: 'item',
    name: 'Product with a long name for the editor',
    price: Money(123400, currency),
    cost: Money(42000, currency),
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
    stockSteps: 12,
  );

  Widget app({
    CatalogItem? item,
    bool dark = true,
    String locale = 'es',
    double scale = 1,
  }) => ProviderScope(
    overrides: [
      countryPackProvider.overrideWithValue(pack),
      catalogCategoriesProvider.overrideWith(
        (ref) => Stream.value(<ProductCategory>[]),
      ),
    ],
    child: MaterialApp(
      theme: dark ? PosPalette.dark() : PosPalette.light(),
      locale: Locale(locale),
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
      home: Scaffold(body: ProductEditorDialog(existing: item)),
    ),
  );

  testWidgets('desktop editing has no stock field and keeps save reachable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(item: existing));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('product-stock')), findsNothing);
    expect(find.byKey(const Key('product-price')), findsOneWidget);
    expect(find.text('Costo unitario (opcional)'), findsOneWidget);
    expect(find.byKey(const Key('product-save')).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creation retains initial stock on narrow scaled layouts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(560, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(locale: 'pt', dark: false, scale: 1.4));
    await tester.pumpAndSettle();
    final stock = find.byKey(const Key('product-stock'));
    expect(stock, findsOneWidget);
    await tester.ensureVisible(stock);
    await tester.enterText(stock, '10');
    await tester.pumpAndSettle();
    expect(find.text('Estoque inicial'), findsOneWidget);
    expect(tester.widget<TextField>(stock).controller!.text, '10');
    expect(find.byKey(const Key('product-save')).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
