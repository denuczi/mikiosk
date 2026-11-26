import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/documents/pdf_document.dart';
import 'package:mikiosk/app/documents/pdf_font_assets.dart';
import 'package:mikiosk/app/documents/pdf_typography.dart';

PdfSnapshot _snapshot(PdfContent content) => PdfSnapshot(
  content: content,
  businessName: 'Comércio São José',
  identity: const ['Av. del Sol 123', 'contacto@ejemplo.com'],
  generated: '25 nov 2026',
  pageLabel: 'Página',
  emptyLabel: 'Sin registros',
  characterNote: 'Unicode codes are shown explicitly.',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PdfFontData fonts;
  setUpAll(() async {
    fonts = await loadPdfFonts();
  });
  Future<Uint8List> render(PdfSnapshot snapshot) =>
      renderPdf(PdfRenderRequest(snapshot, fonts));
  test('Noto Sans preserves supported Unicode and wraps both font weights', () {
    final typography = PdfTypography(fonts);
    const sample = 'São José — acción, € ₹ ₽ ₺ ₩ ₱ ₪ ₦ ₲ ₡';
    expect(typography.safeText(sample), sample);
    expect(typography.hadUnsupported, isFalse);
    expect(typography.safeText('😀 中'), '[U+1F600] [U+4E2D]');
    expect(typography.hadUnsupported, isTrue);
    final text = List.filled(80, 'W').join();
    for (final strong in [false, true]) {
      final wrapped = typography.wrap(text, 60, 9, strong: strong);
      expect(wrapped.replaceAll('\n', ''), text);
      for (final line in wrapped.split('\n')) {
        expect(
          typography.measure(line, 9, strong: strong),
          lessThanOrEqualTo(60),
        );
      }
    }
    expect(typography.wrap('USD 1.234,56', 100, 9), 'USD 1.234,56');
  });

  test('typed rows are immutable and the formatted view preserves labels', () {
    final input = <List<Object>>[
      ['Product', 42],
    ];
    final table = PdfTableData('Rows', ['Name', 'Value'], input);
    input.single[0] = 'Changed';
    expect(table.values.single, ['Product', 42]);
    expect(table.rows.single, ['Product', '42']);
    expect(() => table.values.single[0] = 'Changed', throwsUnsupportedError);
    expect(() => table.rows.single[0] = 'Changed', throwsUnsupportedError);
  });

  test('malformed tables and oversized exports are rejected', () async {
    expect(
      () => PdfTableData(
        'Title',
        ['A', 'B'],
        [
          ['Only one'],
        ],
      ),
      throwsArgumentError,
    );
    final huge = PdfContent('Records', [
      PdfTableData('Rows', [
        'Name',
      ], List.generate(pdfRecordLimit + 1, (i) => ['$i'])),
    ]);
    await expectLater(
      render(_snapshot(huge)),
      throwsA(isA<PdfLimitException>()),
    );
  });

  test(
    'multi-page PDF with long cells and negative trend is generated',
    () async {
      final rows = List.generate(
        175,
        (i) => [
          'Producto $i ${List.filled(35, 'W').join()}',
          'USD 1.234.567,89',
          List.filled(i == 0 ? 160 : 4, '😀').join(),
        ],
      );
      final content = PdfContent(
        'Informe de ventas',
        [
          PdfTableData(
            'Movimientos',
            ['Producto', 'Total', 'Referencia'],
            rows,
            weights: [2, 1.4, 1.2],
            numeric: {1},
          ),
        ],
        trend: PdfTrendData('Evolución', 'Ingresos', 'Gastos', const [
          PdfTrendPoint('nov 26', 1000, -50, 'USD 10,00', 'USD -0,50'),
          PdfTrendPoint('oct 26', 0, 150, 'USD 0,00', 'USD 1,50'),
        ]),
      );
      final bytes = await render(_snapshot(content));
      final raw = latin1.decode(bytes);
      expect(raw, startsWith('%PDF-'));
      expect(raw, contains('/FontFile2'));
      expect(raw, contains('/ToUnicode'));
      expect(raw, isNot(contains('/BaseFont /Helvetica')));
      expect(raw.trimRight(), endsWith('%%EOF'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(raw).length, greaterThan(1));
    },
  );

  test('empty export still generates a labelled PDF', () async {
    final bytes = await render(
      _snapshot(
        PdfContent('Empty', [
          PdfTableData('Rows', ['Name'], []),
        ]),
      ),
    );
    expect(latin1.decode(bytes), startsWith('%PDF-'));
  });
}
