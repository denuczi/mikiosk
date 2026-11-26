import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/inventory/domain/inventory_history.dart';
import 'package:mikiosk/features/inventory/domain/inventory_stock.dart';
import 'package:mikiosk/features/inventory/presentation/inventory_screen.dart';
import 'package:mikiosk/features/inventory/presentation/inventory_list_layout.dart';
import 'package:mikiosk/features/inventory/presentation/inventory_movement_row.dart';
import 'package:mikiosk/features/inventory/presentation/stock_change_dialog.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

import '../../support/catalog_page_fixture.dart';

final class _History implements InventoryHistoryRepository {
  String? selectedProduct;

  @override
  Future<List<InventoryMovement>> history({
    String? productId,
    String search = '',
    InventoryMovementKind? kind,
    int? fromUtcMs,
    int? untilUtcMs,
    int? beforeId,
    int limit = 50,
  }) async {
    selectedProduct = productId;
    return [
      const InventoryMovement(
        id: 1,
        productId: 'rice',
        productName: 'Rice',
        unit: QuantityUnit.each,
        previousSteps: 10,
        resultingSteps: 12,
        kind: InventoryMovementKind.receipt,
        recordedAtUtcMs: 1000,
        deviceId: 'device',
        saleId: null,
        reason: 'Delivery',
      ),
    ];
  }
}

void main() {
  final item = CatalogItem(
    id: 'rice',
    name: 'Rice',
    price: Money(100, Currency('USD', 2)),
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
    stockSteps: 12,
  );

  Widget app(
    Widget child, {
    String locale = 'en',
    double scale = 1,
    bool dark = false,
  }) => MaterialApp(
    theme: dark ? PosPalette.dark() : PosPalette.light(),
    locale: Locale(locale),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets('product history uses its stable identity rather than its name', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(700, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final history = _History();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogPageProvider.overrideWith(
            (ref, query) => fixturePage([item], query),
          ),
          inventoryHistoryRepositoryProvider.overrideWithValue(history),
        ],
        child: app(const InventoryScreen(deviceId: 'device')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rice'), findsOneWidget);
    expect(
      find.byKey(const PageStorageKey<String>('inventory-stock-scroll')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Movement history'));
    await tester.pumpAndSettle();
    expect(history.selectedProduct, 'rice');
    expect(find.text('Reason: Delivery'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inventory-stock-tab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-history-tab')));
    await tester.pumpAndSettle();
    expect(history.selectedProduct, isNull);
    expect(
      find.byKey(const PageStorageKey<String>('inventory-history-scroll')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'wide inventory aligns stock values and keeps zero reservations visible',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1250, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            catalogPageProvider.overrideWith(
              (ref, query) => fixturePage([item], query),
            ),
          ],
          child: app(const InventoryScreen(deviceId: 'device')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inventory-stock-header')), findsOneWidget);
      final values = tester
          .widgetList<InventoryValue>(find.byType(InventoryValue))
          .toList();
      expect(values.map((value) => value.label), [
        'Physical stock',
        'Reserved',
        'Available',
      ]);
      expect(values.map((value) => value.value), ['12 pc', '0 pc', '12 pc']);
      expect(values.last.emphasized, isTrue);
      expect(values.every((value) => !value.compact), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'stock filter queries the catalog rather than filtering a loaded page',
    (tester) async {
      final queries = <CatalogPageQuery>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            catalogPageProvider.overrideWith((ref, query) {
              queries.add(query);
              return fixturePage([item], query);
            }),
          ],
          child: app(const InventoryScreen(deviceId: 'device')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('inventory-stock-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Active without available stock'));
      await tester.pumpAndSettle();
      expect(queries.last.scope, CatalogPageScope.outOfStock);
      expect(queries.last.offset, 0);
      expect(find.text('Rice'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('migration observations do not look like stock receipts', (
    tester,
  ) async {
    const baseline = InventoryMovement(
      id: 4,
      productId: 'rice',
      productName: 'Rice',
      unit: QuantityUnit.each,
      previousSteps: 0,
      resultingSteps: 117,
      kind: InventoryMovementKind.baseline,
      recordedAtUtcMs: 1000,
      deviceId: 'device',
      saleId: null,
    );
    await tester.pumpWidget(
      app(
        const SingleChildScrollView(
          child: InventoryMovementRow(entry: baseline, compact: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Migration balance'), findsOneWidget);
    final values = tester
        .widgetList<InventoryValue>(find.byType(InventoryValue))
        .toList();
    expect(values.map((value) => value.value), ['—', '—', '117 pc']);
    expect(find.text('+117 pc'), findsNothing);
    await tester.tap(find.byKey(const Key('inventory-movement-4')));
    await tester.pumpAndSettle();
    expect(find.text('Movement details'), findsOneWidget);
    expect(
      find.text(
        'This is the recorded opening balance, not a receipt or sale. There is no previous ledger balance.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'movement details retain exact fractional quantity and sale reference',
    (tester) async {
      const sale = InventoryMovement(
        id: 5,
        productId: 'rice',
        productName: 'Rice',
        unit: QuantityUnit.kilogram,
        previousSteps: 2500,
        resultingSteps: 1250,
        kind: InventoryMovementKind.sale,
        recordedAtUtcMs: 1000,
        deviceId: 'device',
        saleId: 'sale-reference',
      );
      await tester.pumpWidget(
        app(
          const SingleChildScrollView(
            child: InventoryMovementRow(entry: sale, compact: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final values = tester
          .widgetList<InventoryValue>(find.byType(InventoryValue))
          .toList();
      expect(values.map((value) => value.value), [
        '2.5 kg',
        '−1.25 kg',
        '1.25 kg',
      ]);
      await tester.tap(find.byKey(const Key('inventory-movement-5')));
      await tester.pumpAndSettle();
      expect(find.text('Sale reference'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SelectableText && widget.data == 'sale-reference',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow inventory uses labeled values with large text in dark mode',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(700, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final history = _History();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            catalogPageProvider.overrideWith(
              (ref, query) => fixturePage([item], query),
            ),
            inventoryHistoryRepositoryProvider.overrideWithValue(history),
          ],
          child: app(
            const InventoryScreen(deviceId: 'device'),
            locale: 'es',
            scale: 1.6,
            dark: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inventory-stock-header')), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('Stock físico'), findsOneWidget);
      expect(find.text('Reservado'), findsOneWidget);
      expect(find.text('Disponible'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('inventory-history-tab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inventory-history-header')), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('Variación'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wide history separates movement, previous, change and result', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1250, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogPageProvider.overrideWith(
            (ref, query) => fixturePage([item], query),
          ),
          inventoryHistoryRepositoryProvider.overrideWithValue(_History()),
        ],
        child: app(const InventoryScreen(deviceId: 'device')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-history-tab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inventory-history-header')), findsOneWidget);
    expect(find.text('Reason: Delivery'), findsOneWidget);
    final values = tester
        .widgetList<InventoryValue>(find.byType(InventoryValue))
        .toList();
    expect(values.map((value) => value.value), ['10 pc', '+2 pc', '12 pc']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stock receipt requires a reason before invoking persistence', (
    tester,
  ) async {
    final saved = <InventoryStockChange>[];
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => StockChangeDialog(
                product: item,
                operation: InventoryStockOperation.receipt,
                onSave: (change) async {
                  saved.add(change);
                },
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('inventory-quantity')), '2');
    await tester.tap(find.byKey(const Key('inventory-save')));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    expect(
      find.text('Enter a valid reason (up to 240 characters).'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const Key('inventory-reason')),
      'Delivery',
    );
    await tester.tap(find.byKey(const Key('inventory-save')));
    await tester.pumpAndSettle();
    expect(saved.single.resultingSteps, 14);
    expect(saved.single.reason, 'Delivery');
    expect(tester.takeException(), isNull);
  });
}
