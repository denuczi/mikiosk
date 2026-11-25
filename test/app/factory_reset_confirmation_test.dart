import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/widgets/storage_maintenance.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  for (final entry in {
    'es': 'ELIMINAR TODO',
    'en': 'DELETE EVERYTHING',
    'pt': 'EXCLUIR TUDO',
  }.entries) {
    testWidgets('factory reset requires two confirmations in ${entry.key}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(540, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      bool? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(entry.key),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const Key('start-reset-test'),
                onPressed: () async {
                  confirmed = await confirmFactoryReset(context);
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('start-reset-test')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('factory-reset-phrase')), findsNothing);
      expect(confirmed, isNull);
      await tester.tap(find.byKey(const Key('factory-reset-continue')));
      await tester.pumpAndSettle();
      final input = find.byKey(const Key('factory-reset-phrase'));
      final button = find.byKey(const Key('factory-reset-final'));
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).data,
        entry.value,
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      for (final invalid in [
        entry.value.toLowerCase(),
        ' ${entry.value.replaceFirst(' ', '  ')} ',
        '${entry.value}!',
        '   ',
      ]) {
        await tester.enterText(input, invalid);
        await tester.pump();
        expect(tester.widget<FilledButton>(button).onPressed, isNull);
      }
      for (final valid in [
        entry.value,
        ' ${entry.value}',
        '${entry.value} ',
        '  ${entry.value}  ',
      ]) {
        await tester.enterText(input, valid);
        await tester.pump();
        expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      }
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
