import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/features/taxes/presentation/tax_management_screen.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('tax preview is clearly distinct from checkout', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taxRulesProvider.overrideWith((ref) => Stream.value(<TaxRule>[])),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(body: TaxManagementScreen()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Impuestos'), findsOneWidget);
    expect(
      find.textContaining('No generan comprobantes fiscales'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('tax-add')));
    await tester.pump();
    expect(find.byKey(const Key('tax-name')), findsOneWidget);
    expect(find.byKey(const Key('tax-rate')), findsOneWidget);
    expect(find.byKey(const Key('tax-save')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tax rules expose aligned desktop columns and compact labels', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const rule = TaxRule(
      id: 'vat',
      name: 'IVA',
      scope: TaxScope.order,
      mode: TaxMode.added,
      rateBasisPoints: 2100,
      active: true,
      rowVersion: 1,
    );
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taxRulesProvider.overrideWith((ref) => Stream.value([rule])),
        ],
        child: MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(body: TaxManagementScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nombre del impuesto'), findsOneWidget);
    expect(find.text('21%'), findsOneWidget);
    expect(find.text('Agregado al precio'), findsOneWidget);
    expect(find.text('Todo el pedido'), findsOneWidget);
    expect(find.text('Impuesto activo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(560, 600));
    await tester.pumpAndSettle();
    expect(find.text('Porcentaje'), findsOneWidget);
    expect(find.text('21%'), findsOneWidget);
    final edit = find.byKey(const Key('tax-edit-vat'));
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tax-save')).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
