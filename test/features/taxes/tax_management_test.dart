import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/providers.dart';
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
}
