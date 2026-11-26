import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/documents/pdf_font_assets.dart';
import 'package:mikiosk/app/documents/pdf_typography.dart';
import 'package:mikiosk/app/documents/receipt_document.dart';
import 'package:mikiosk/app/documents/receipt_pdf.dart';
import 'package:mikiosk/core/domain/receipt_preferences.dart';
import 'package:pdf/pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PdfFontData fonts;
  setUpAll(() async {
    fonts = await loadPdfFonts();
  });

  ReceiptDocument document(int count, {bool qr = false}) => ReceiptDocument(
    title: 'Receipt',
    characterNote: 'Unsupported character',
    blocks: [
      const ReceiptBlock(
        'Café São José',
        strong: true,
        large: true,
        center: true,
      ),
      for (var i = 0; i < count; i++) ...[
        ReceiptBlock('Product $i ${List.filled(30, 'W').join()}'),
        const ReceiptBlock('1 × USD 12.34', amount: 'USD 12.34'),
      ],
      const ReceiptBlock(
        'TOTAL',
        amount: 'USD 12.34',
        strong: true,
        large: true,
      ),
      if (qr)
        const ReceiptBlock(
          'MIKIOSK:SALE:12345678-1234-7234-8234-123456789abc',
          qr: true,
        ),
    ],
  );

  test(
    'short thermal tickets use physical width and content-dependent height',
    () async {
      final short = await renderReceipt(
        ReceiptRenderRequest(
          document(1),
          const ReceiptPreferences(paper: ReceiptPaper.thermal58, margin: 5),
          fonts,
        ),
      );
      final longer = await renderReceipt(
        ReceiptRenderRequest(
          document(4),
          const ReceiptPreferences(paper: ReceiptPaper.thermal58, margin: 5),
          fonts,
        ),
      );
      expect(short.format.width / PdfPageFormat.mm, closeTo(58, .001));
      expect(short.format.height, lessThan(longer.format.height));
      expect(short.pageCount, 1);
      expect(latin1.decode(short.bytes), startsWith('%PDF-'));
    },
  );

  test(
    'A4, Letter, 80 mm and custom formats have exact media dimensions',
    () async {
      for (final (paper, width, height) in [
        (ReceiptPaper.a4, 210.0, 297.0),
        (ReceiptPaper.letter, 215.9, 279.4),
        (ReceiptPaper.thermal80, 80.0, null),
        (ReceiptPaper.custom, 76.0, null),
      ]) {
        final result = await renderReceipt(
          ReceiptRenderRequest(
            document(1),
            ReceiptPreferences(paper: paper, width: 76),
            fonts,
          ),
        );
        expect(result.format.width / PdfPageFormat.mm, closeTo(width, .01));
        if (height != null) {
          expect(result.format.height / PdfPageFormat.mm, closeTo(height, .01));
        }
      }
    },
  );

  test(
    'large tickets paginate with a bounded raster size and optional QR',
    () async {
      final result = await renderReceipt(
        ReceiptRenderRequest(
          document(150, qr: true),
          const ReceiptPreferences(paper: ReceiptPaper.thermal58, margin: 5),
          fonts,
        ),
      );
      expect(result.pageCount, greaterThan(1));
      expect(
        result.format.height / PdfPageFormat.mm,
        lessThanOrEqualTo(maxRollSegmentMm + .001),
      );
      expect(
        RegExp(r'/Type\s*/Page\b')
            .allMatches(latin1.decode(result.bytes))
            .length,
        result.pageCount,
      );
    },
  );

  test('oversized amounts and documents fail instead of truncating', () async {
    final oversized = ReceiptDocument(
      title: 'Receipt',
      characterNote: 'Unsupported',
      blocks: [ReceiptBlock('TOTAL', amount: List.filled(150, '9').join())],
    );
    await expectLater(
      renderReceipt(
        ReceiptRenderRequest(
          oversized,
          const ReceiptPreferences(paper: ReceiptPaper.thermal58),
          fonts,
        ),
      ),
      throwsA(isA<ReceiptLimitException>()),
    );
    await expectLater(
      renderReceipt(
        ReceiptRenderRequest(
          document(10000),
          const ReceiptPreferences(paper: ReceiptPaper.thermal58),
          fonts,
        ),
      ),
      throwsA(isA<ReceiptLimitException>()),
    );
  });
}
