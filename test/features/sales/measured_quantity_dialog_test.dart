import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/sales/presentation/widgets/measured_quantity_dialog.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'measured quantity dialog rejects invalid precision and accepts comma',
    (tester) async {
      ExactQuantity? submitted;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  submitted = await showDialog<ExactQuantity>(
                    context: context,
                    builder: (context) => const MeasuredQuantityDialog(
                      unit: QuantityUnit.kilogram,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final input = find.byKey(const Key('measured-add-quantity'));
      await tester.enterText(input, '0.1234');
      await tester.tap(find.text('Add to cart'));
      await tester.pumpAndSettle();
      expect(find.byType(MeasuredQuantityDialog), findsOneWidget);
      await tester.enterText(input, '0,125');
      await tester.tap(find.text('Add to cart'));
      await tester.pumpAndSettle();
      expect(submitted?.steps, 125);
      expect(find.byType(MeasuredQuantityDialog), findsNothing);
    },
  );
}
