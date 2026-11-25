import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/app/documents/pdf_export_dialogs.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

Widget _app(WidgetBuilder builder, {bool dark = false}) => MaterialApp(
  theme: dark ? PosPalette.dark() : PosPalette.light(),
  locale: const Locale('en'),
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Builder(builder: builder)),
);

Future<Uint8List> _unavailablePreview() async =>
    throw StateError('No raster plugin in widget test');

void main() {
  testWidgets('Excel defaults to contacts and respects explicit exclusion', (
    tester,
  ) async {
    (bool, bool, bool)? result;
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () async {
            result = await showDialog<(bool, bool, bool)>(
              context: context,
              builder: (_) => const PdfScopeDialog(
                allLabel: 'All customers',
                customerContacts: true,
                chooseFormat: true,
              ),
            );
          },
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final contacts = find.byType(CheckboxListTile);
    expect(tester.widget<CheckboxListTile>(contacts).value, isFalse);
    await tester.tap(find.text('Excel (.xlsx)'));
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(contacts).value, isTrue);
    final confirm = find.byKey(const Key('pdf-scope-confirm'));
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, (false, true, true));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excel (.xlsx)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(contacts);
    await tester.pumpAndSettle();
    await tester.tap(contacts);
    await tester.pumpAndSettle();
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, (false, false, true));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'scope defaults to filtered and contacts require explicit consent',
    (tester) async {
      (bool, bool)? result;
      await tester.binding.setSurfaceSize(const Size(440, 650));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          (context) => TextButton(
            onPressed: () async {
              result = await showDialog<(bool, bool)>(
                context: context,
                builder: (_) => const PdfScopeDialog(
                  allLabel: 'All customers',
                  customerContacts: true,
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      expect(
        find.byKey(const Key('pdf-scope-confirm')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('pdf-scope-confirm')));
      await tester.pumpAndSettle();
      expect(result, (false, false));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pdf-scope-all')));
      await tester.pumpAndSettle();
      expect(result, (false, false));
      final contacts = find.byType(CheckboxListTile);
      await tester.ensureVisible(contacts);
      await tester.pumpAndSettle();
      await tester.tap(contacts);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pdf-scope-confirm')));
      await tester.pumpAndSettle();
      expect(result, (true, true));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'successful save closes preview and confirms on originating screen',
    (tester) async {
      final completion = Completer<String?>();
      var calls = 0;
      await tester.pumpWidget(
        _app(
          (context) => TextButton(
            onPressed: () async {
              final path = await showDialog<String>(
                context: context,
                barrierDismissible: false,
                builder: (_) => PdfPreviewDialog(
                  title: 'Sales history',
                  raster: _unavailablePreview,
                  save: (_) {
                    calls++;
                    return completion.future;
                  },
                  printDocument: () async => true,
                ),
              );
              if (path != null && context.mounted) {
                await showPdfSavedConfirmation(context, path);
              }
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('pdf-preview-save'));
      await tester.tap(save);
      await tester.pump();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(calls, 1);
      expect(find.byType(PdfPreviewDialog), findsOneWidget);
      completion.complete('/tmp/history.pdf');
      await tester.pumpAndSettle();
      expect(find.byType(PdfPreviewDialog), findsNothing);
      expect(find.text('PDF saved.'), findsOneWidget);
      expect(find.text('history.pdf'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancel and failure retain preview, printing does not report a save',
    (tester) async {
      var calls = 0;
      await tester.binding.setSurfaceSize(const Size(440, 650));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          (context) => TextButton(
            onPressed: () => showDialog<String>(
              context: context,
              builder: (_) => PdfPreviewDialog(
                title: 'Products',
                raster: _unavailablePreview,
                save: (_) async {
                  calls++;
                  if (calls == 1) {
                    return null;
                  }
                  throw StateError('Disk full');
                },
                printDocument: () async => true,
              ),
            ),
            child: const Text('Open'),
          ),
          dark: true,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('pdf-preview-save'));
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(PdfPreviewDialog), findsOneWidget);
      expect(find.text('PDF saved.'), findsNothing);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(PdfPreviewDialog), findsOneWidget);
      final l = AppLocalizations.of(tester.element(save))!;
      expect(find.text(l.pdfSaveFailed).hitTestable(), findsOneWidget);
      await tester.tap(find.text(l.pdfPrint));
      await tester.pumpAndSettle();
      expect(find.text(l.pdfPrintSent), findsOneWidget);
      expect(find.text('PDF saved.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('raster failures stay local during navigation and after close', (
    tester,
  ) async {
    final calls = <int>[];
    final secondPage = Completer<Uint8List>();
    final thirdPage = Completer<Uint8List>();
    Future<Uint8List> raster(int page) {
      calls.add(page);
      if (page == 0) {
        throw StateError('Synchronous raster failure');
      }
      return page == 1 ? secondPage.future : thirdPage.future;
    }

    await tester.pumpWidget(
      _app(
        (context) => TextButton(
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
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final next = find.byKey(const Key('pdf-preview-next'));
    final previous = find.byKey(const Key('pdf-preview-previous'));
    final l = AppLocalizations.of(tester.element(next))!;
    expect(calls, [0]);
    expect(find.text(l.pdfPreviewFailed), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pump();
    expect(calls, [0, 1]);
    expect(tester.widget<IconButton>(next).onPressed, isNull);
    expect(tester.widget<IconButton>(previous).onPressed, isNull);
    secondPage.completeError(StateError('Asynchronous raster failure'));
    await tester.pumpAndSettle();
    expect(find.text(l.pdfPreviewFailed), findsOneWidget);
    expect(tester.widget<IconButton>(next).onPressed, isNotNull);
    expect(tester.widget<IconButton>(previous).onPressed, isNotNull);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pump();
    expect(calls, [0, 1, 2]);
    final close = find.text(l.close);
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byType(PdfPreviewDialog), findsNothing);
    thirdPage.completeError(StateError('Raster failed after close'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('nested detail displays confirmation above the detail dialog', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Sale detail'),
              actions: [
                TextButton(
                  onPressed: () =>
                      showPdfSavedConfirmation(context, '/tmp/receipt.pdf'),
                  child: const Text('Confirm save'),
                ),
              ],
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm save'));
    await tester.pumpAndSettle();
    expect(find.text('PDF saved.').hitTestable(), findsOneWidget);
    expect(find.text('/tmp/receipt.pdf'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('combined export selects Excel and preserves scope', (
    tester,
  ) async {
    (bool, bool, bool)? result;
    await tester.binding.setSurfaceSize(const Size(440, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () async {
            result = await showDialog<(bool, bool, bool)>(
              context: context,
              builder: (_) => const PdfScopeDialog(
                allLabel: 'All products',
                customerContacts: false,
                chooseFormat: true,
              ),
            );
          },
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excel (.xlsx)'));
    await tester.pumpAndSettle();
    final all = find.byKey(const Key('pdf-scope-all'));
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pdf-scope-confirm')));
    await tester.pumpAndSettle();
    expect(result, (true, false, true));
    expect(tester.takeException(), isNull);
  });
}
