import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../features/catalog/domain/barcode_labels.dart';
import 'pdf_typography.dart';

/// Immutable snapshot. No database connections or Flutter objects enter the
/// renderer. Copies refer to the same product, never to a new barcode.
final class BarcodeLabelEntry {
  const BarcodeLabelEntry({
    required this.productName,
    required this.code,
    required this.copies,
    this.name,
    this.store,
    this.price,
    this.unit,
  });

  final String productName, code;
  final int copies;
  final String? name, store, price, unit;
}

final class BarcodeLabelJob {
  BarcodeLabelJob(this.layout, List<BarcodeLabelEntry> entries, this.fonts)
    : entries = List.unmodifiable(entries) {
    if (entries.isEmpty ||
        entries.length > maxLabelProducts ||
        entries.any(
          (entry) => entry.copies < 1 || entry.copies > maxLabelCopies,
        ) ||
        entries.map((entry) => entry.code).toSet().length != entries.length) {
      throw const FormatException('Invalid label entries');
    }
    layout.pages(total);
  }

  final BarcodeLabelLayout layout;
  final List<BarcodeLabelEntry> entries;
  final PdfFontData fonts;
  int get total => entries.fold(0, (sum, entry) => sum + entry.copies);
  int get pageCount => layout.pages(total);
}

final class BarcodeLabelRenderException implements Exception {
  const BarcodeLabelRenderException(this.productName);
  final String productName;
}

final class BarcodeLabelPdf {
  const BarcodeLabelPdf(
    this.bytes,
    this.shortenedNames,
    this.unsupportedGlyphs,
  );
  final Uint8List bytes;
  final bool shortenedNames, unsupportedGlyphs;
}

PdfPageFormat labelPageFormat(BarcodeLabelLayout layout) => PdfPageFormat(
  layout.paperWidth * PdfPageFormat.mm,
  layout.paperHeight * PdfPageFormat.mm,
  marginAll: 0,
);

final class _LabelContent {
  const _LabelContent(this.entry, this.lines, this.geometry, this.barHeight);
  final BarcodeLabelEntry entry;
  final List<({String text, bool strong})> lines;
  final LabelBarcodeGeometry geometry;
  final double barHeight;
}

/// Fixed-size vector pages. Quiet zones and human-readable data are never
/// cropped. Non-critical names can be shortened, with a visible preview notice.
Future<BarcodeLabelPdf> renderBarcodeLabels(BarcodeLabelJob job) async {
  const mm = PdfPageFormat.mm;
  const lineHeight = 3.5;
  const fontSize = 8.0;
  final typography = PdfTypography(job.fonts);
  final font = pw.Font.ttf(job.fonts.regular);
  final bold = pw.Font.ttf(job.fonts.bold);
  final width = job.layout.width;
  final height = job.layout.height;
  var shortened = false;

  String fit(String text, bool strong, {required bool canShorten}) {
    final safe = typography.safeText(text);
    final available = (width - 4) * mm * .95;
    if (typography.measure(safe, fontSize, strong: strong) <= available) {
      return safe;
    }
    if (!canShorten) {
      throw const FormatException('Label text does not fit');
    }
    shortened = true;
    var prefix = safe;
    while (prefix.isNotEmpty &&
        typography.measure('$prefix...', fontSize, strong: strong) >
            available) {
      prefix = prefix.substring(0, prefix.length - 1);
    }
    if (prefix.isEmpty) {
      throw const FormatException('Label name does not fit');
    }
    return '${prefix.trimRight()}...';
  }

  final contents = <_LabelContent>[];
  for (final entry in job.entries) {
    try {
      final lines = <({String text, bool strong})>[
        if (entry.store case final store?)
          (text: fit(store, false, canShorten: true), strong: false),
        if (entry.name case final name?)
          (text: fit(name, true, canShorten: true), strong: true),
        if (entry.price case final price?)
          (text: fit(price, true, canShorten: false), strong: true),
        if (entry.unit case final unit?)
          (text: fit(unit, false, canShorten: false), strong: false),
      ];
      // 2 mm padding on every edge, one line for the exact code, and 1 mm
      // clearance between the bars and text.
      final barHeight = height - 4 - (lines.length + 1) * lineHeight - 1;
      final geometry = LabelBarcodeGeometry(entry.code, width, barHeight);
      fit(entry.code, false, canShorten: false);
      contents.add(_LabelContent(entry, lines, geometry, barHeight));
    } on Exception {
      throw BarcodeLabelRenderException(entry.productName);
    }
  }

  pw.Widget line(String value, bool strong) => pw.SizedBox(
    height: lineHeight * mm,
    child: pw.Center(
      child: pw.Text(
        value,
        style: pw.TextStyle(
          font: strong ? bold : font,
          fontSize: fontSize,
          color: PdfColors.black,
        ),
      ),
    ),
  );

  pw.Widget label(_LabelContent content) => pw.Container(
    width: width * mm,
    height: height * mm,
    padding: pw.EdgeInsets.all(2 * mm),
    color: PdfColors.white,
    child: pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        for (final item in content.lines) line(item.text, item.strong),
        pw.SizedBox(height: .5 * mm),
        pw.BarcodeWidget(
          barcode: labelBarcode(content.entry.code),
          data: content.entry.code,
          width: content.geometry.barWidth * mm,
          height: content.barHeight * mm,
          drawText: false,
          color: PdfColors.black,
          backgroundColor: PdfColors.white,
        ),
        pw.SizedBox(height: .5 * mm),
        line(content.entry.code, false),
      ],
    ),
  );

  // Bounded by maxLabelCopies and maxLabelPages; only one page's widgets are
  // constructed at a time. The PDF itself is retained once for preview/save.
  final document = pw.Document();
  final format = labelPageFormat(job.layout);
  var entryIndex = 0;
  var entryCopy = 0;
  var index = 0;
  final pageCount = job.pageCount;
  final total = job.total;
  for (var page = 0; page < pageCount; page++) {
    final positioned = <pw.Widget>[];
    while (index < total) {
      final location = job.layout.position(index);
      if (location.page != page) {
        break;
      }
      final content = contents[entryIndex];
      positioned.add(
        pw.Positioned(
          left: location.x * mm,
          top: location.y * mm,
          child: label(content),
        ),
      );
      index++;
      entryCopy++;
      if (entryCopy == content.entry.copies) {
        entryCopy = 0;
        entryIndex++;
      }
    }
    document.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.SizedBox(
          width: format.width,
          height: format.height,
          child: pw.Stack(children: positioned),
        ),
      ),
    );
  }
  return BarcodeLabelPdf(
    await document.save(),
    shortened,
    typography.hadUnsupported,
  );
}
