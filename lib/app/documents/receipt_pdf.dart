import 'dart:math' as math;
import 'dart:typed_data';

import 'package:barcode/barcode.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/domain/receipt_preferences.dart';
import 'pdf_typography.dart';
import 'receipt_document.dart';

final class ReceiptRenderRequest {
  const ReceiptRenderRequest(this.document, this.preferences, this.fonts);
  final ReceiptDocument document;
  final ReceiptPreferences preferences;
  final PdfFontData fonts;
}

final class ReceiptPdf {
  const ReceiptPdf(
    this.bytes,
    this.format,
    this.pageCount,
    this.unsupportedGlyphs,
  );
  final Uint8List bytes;
  final PdfPageFormat format;
  final int pageCount;
  final bool unsupportedGlyphs;
}

final class ReceiptLimitException implements Exception {
  const ReceiptLimitException();
}

/// Bound native raster allocation and driver page length. Never truncate a sale.
const maxReceiptPages = 200;
const maxRollSegmentMm = 240.0;

Future<ReceiptPdf> renderReceipt(ReceiptRenderRequest request) async {
  final settings = request.preferences;
  settings.validate();
  const mm = PdfPageFormat.mm;
  final width = settings.paperWidth * mm;
  final margin = settings.margin * mm;
  final verticalMargin = settings.verticalMargin * mm;
  final available = width - margin * 2;
  final fontSize = settings.roll ? 9.0 : 11.0;
  final rowHeight = fontSize * 1.55;
  const qrHeight = 34 * mm;
  final maxHeight =
      (settings.roll
          ? maxRollSegmentMm
          : settings.paper == ReceiptPaper.a4
          ? 297.0
          : 279.4) *
      mm;
  final capacity = maxHeight - 2 * verticalMargin - 2 - rowHeight;
  const logoHeight = 42.0;
  final logo = request.document.logo;
  final image = settings.showLogo && logo != null ? pw.MemoryImage(logo) : null;
  final typography = PdfTypography(request.fonts);
  final pages = <List<ReceiptBlock>>[[]];
  var used = image == null ? 0.0 : logoHeight;
  var maxUsed = used;

  double sizeOf(ReceiptBlock line) => line.large
      ? fontSize * 1.2
      : line.small
      ? fontSize * .8
      : fontSize;
  double heightOf(ReceiptBlock line) => line.qr
      ? qrHeight
      : line.rule
      ? rowHeight * .65
      : sizeOf(line) * 1.55;
  void nextPage() {
    if (pages.length >= maxReceiptPages) throw const ReceiptLimitException();
    pages.add([]);
    used = 0;
  }

  void addGroup(List<ReceiptBlock> group) {
    final height = group.fold<double>(0, (sum, line) => sum + heightOf(line));
    // Keep labels and amounts together. Extremely long free text may span pages.
    if (height <= capacity && used + height > capacity) nextPage();
    for (final line in group) {
      final lineHeight = heightOf(line);
      if (used + lineHeight > capacity) nextPage();
      pages.last.add(line);
      used += lineHeight;
      maxUsed = math.max(maxUsed, used);
    }
  }

  List<ReceiptBlock> wrap(ReceiptBlock block) {
    final text = typography.wrap(
      block.text,
      available,
      sizeOf(block),
      strong: block.strong,
    );
    return [
      for (final line in text.isEmpty ? [''] : text.split('\n'))
        ReceiptBlock(
          line,
          strong: block.strong,
          large: block.large,
          small: block.small,
          center: block.center,
          right: block.right,
        ),
    ];
  }

  void append(ReceiptBlock block) {
    if (block.qr || block.rule) {
      addGroup([block]);
      return;
    }
    final amount = block.amount;
    if (amount == null) {
      addGroup(wrap(block));
      return;
    }
    final labelWidth = typography.measure(
      block.text,
      sizeOf(block),
      strong: block.strong,
    );
    final amountWidth = typography.measure(
      amount,
      sizeOf(block),
      strong: block.strong,
    );
    if (amountWidth > available * .95) {
      if (!block.large) throw const ReceiptLimitException();
      append(ReceiptBlock(block.text, strong: block.strong, amount: amount));
      return;
    }
    if (labelWidth + amountWidth + 8 <= available * .95) {
      addGroup([
        ReceiptBlock(
          typography.safeText(block.text),
          strong: block.strong,
          large: block.large,
          small: block.small,
          amount: typography.safeText(amount),
        ),
      ]);
    } else {
      addGroup([
        ...wrap(
          ReceiptBlock(
            block.text,
            strong: block.strong,
            large: block.large,
            small: block.small,
          ),
        ),
        ReceiptBlock(
          typography.safeText(amount),
          strong: block.strong,
          large: block.large,
          small: block.small,
          right: true,
        ),
      ]);
    }
  }

  for (final block in request.document.blocks) {
    append(block);
  }
  if (typography.hadUnsupported) {
    append(ReceiptBlock(request.document.characterNote));
  }
  final height = settings.roll
      ? math.min(
          maxHeight,
          math.max(
            35 * mm,
            maxUsed +
                2 * verticalMargin +
                2 +
                (pages.length > 1 ? rowHeight : 0),
          ),
        )
      : maxHeight;
  // All segments use the same media size to avoid driver-dependent mixed
  // formats. A single short receipt uses only its actual length.
  final format = PdfPageFormat(
    width,
    height,
    marginLeft: margin,
    marginRight: margin,
    marginTop: verticalMargin,
    marginBottom: verticalMargin,
  );
  final regular = pw.Font.ttf(request.fonts.regular);
  final bold = pw.Font.ttf(request.fonts.bold);
  final pdf = pw.Document();
  pw.Widget text(String value, bool strong, {double? size}) => pw.Text(
    value,
    style: pw.TextStyle(
      font: strong ? bold : regular,
      fontSize: size ?? fontSize,
      color: PdfColors.black,
    ),
  );
  for (var i = 0; i < pages.length; i++) {
    final lines = pages[i];
    pdf.addPage(
      pw.Page(
        pageFormat: format,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (i == 0 && image != null)
              pw.SizedBox(
                height: logoHeight,
                child: pw.Center(
                  child: pw.Image(
                    image,
                    width: math.min(available, 110.0),
                    height: logoHeight - 4,
                    fit: pw.BoxFit.contain,
                  ),
                ),
              ),
            for (final line in lines)
              if (line.qr)
                // 26 mm vector symbol inside a white area with ample quiet zone.
                pw.SizedBox(
                  height: qrHeight,
                  child: pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: Barcode.qrCode(),
                      data: line.text,
                      width: 26 * mm,
                      height: 26 * mm,
                      drawText: false,
                      color: PdfColors.black,
                      backgroundColor: PdfColors.white,
                    ),
                  ),
                )
              else if (line.rule)
                pw.SizedBox(
                  height: heightOf(line),
                  child: pw.Center(
                    child: pw.Container(
                      height: .7,
                      width: available,
                      color: PdfColors.black,
                    ),
                  ),
                )
              else
                pw.SizedBox(
                  height: heightOf(line),
                  child: pw.Align(
                    alignment: line.center
                        ? pw.Alignment.center
                        : line.right
                        ? pw.Alignment.centerRight
                        : pw.Alignment.centerLeft,
                    child: line.amount == null
                        ? text(line.text, line.strong, size: sizeOf(line))
                        : pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              text(line.text, line.strong, size: sizeOf(line)),
                              text(
                                line.amount!,
                                line.strong,
                                size: sizeOf(line),
                              ),
                            ],
                          ),
                  ),
                ),
            if (pages.length > 1)
              pw.SizedBox(
                height: rowHeight,
                child: pw.Center(
                  child: text('${i + 1}/${pages.length}', false),
                ),
              ),
          ],
        ),
      ),
    );
  }
  return ReceiptPdf(
    await pdf.save(),
    format,
    pages.length,
    typography.hadUnsupported,
  );
}
