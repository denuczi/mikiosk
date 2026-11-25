import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/documents/pdf_document.dart';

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
  test(
    'long unbroken text and unsupported glyphs are never silently clipped',
    () {
      final text = List.filled(80, 'W').join();
      final wrapped = pdfWrapForWidth(text, 60, 9);
      expect(wrapped.replaceAll('\n', ''), text);
      expect(wrapped.split('\n').every((l) => l.length <= 7), isTrue);
      expect(pdfSafeText('São José ñ 😀'), 'São José ñ [U+1F600]');
      expect(pdfWrapForWidth('USD 1.234,56', 100, 9), 'USD 1.234,56');
    },
  );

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
      renderPdf(_snapshot(huge)),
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
      final bytes = await renderPdf(_snapshot(content));
      final raw = latin1.decode(bytes);
      expect(raw, startsWith('%PDF-'));
      expect(raw.trimRight(), endsWith('%%EOF'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(raw).length, greaterThan(1));
    },
  );

  test('empty export still generates a labelled PDF', () async {
    final bytes = await renderPdf(
      _snapshot(
        PdfContent('Empty', [
          PdfTableData('Rows', ['Name'], []),
        ]),
      ),
    );
    expect(latin1.decode(bytes), startsWith('%PDF-'));
  });
}
