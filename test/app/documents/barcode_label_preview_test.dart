import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/documents/pdf_export_dialogs.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'preview requests only the selected page and never rasterizes all pages',
    (tester) async {
      final calls = <int>[];
      Future<Uint8List> raster(int page) async {
        calls.add(page);
        throw StateError('No raster plugin in widget test');
      }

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
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => PdfPreviewDialog(
                    title: 'Labels',
                    raster: () => raster(0),
                    rasterPage: raster,
                    pageCount: 3,
                    save: (_) async => null,
                    printDocument: () async => false,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(calls, [0]);
      final next = find.byKey(const Key('pdf-preview-next'));
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(calls, [0, 1]);
      final previous = find.byKey(const Key('pdf-preview-previous'));
      await tester.ensureVisible(previous);
      await tester.tap(previous);
      await tester.pumpAndSettle();
      expect(calls, [0, 1, 0]);
      expect(tester.takeException(), isNull);
    },
  );
}
