import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_typography.dart';

/// Immutable, presentation-ready data shared by the preview and final export.
/// No database connections or Flutter objects cross the rendering isolate.
final class PdfTableData {
  PdfTableData(
    this.title,
    List<String> headers,
    List<List<Object>> rows, {
    List<double>? weights,
    Set<int> numeric = const {},
  }) : headers = List<String>.unmodifiable(headers),
       values = List<List<Object>>.unmodifiable(
         rows.map(List<Object>.unmodifiable),
       ),
       weights = List<double>.unmodifiable(
         weights ?? List<double>.filled(headers.length, 1.0),
       ),
       numeric = Set<int>.unmodifiable(numeric) {
    if (headers.isEmpty ||
        this.weights.length != headers.length ||
        this.weights.any((w) => !w.isFinite || w <= 0) ||
        values.any((r) => r.length != headers.length)) {
      throw ArgumentError('Invalid document table');
    }
  }
  final String title;
  final List<String> headers;
  final List<List<Object>> values;

  /// Compatibility view for callers that need the entire formatted matrix.
  /// The renderers use [values] directly, one row at a time.
  List<List<String>> get rows => List<List<String>>.unmodifiable(
    values.map((r) => List<String>.unmodifiable(r.map((v) => v.toString()))),
  );
  final List<double> weights;
  final Set<int> numeric;
}

final class PdfContent {
  PdfContent(
    this.title,
    List<PdfTableData> tables, {
    List<String> scope = const [],
    List<String> notes = const [],
    this.landscape = false,
    this.trend,
    this.receipt = false,
    this.xlsxListOnly = false,
  }) : tables = List<PdfTableData>.unmodifiable(tables),
       scope = List<String>.unmodifiable(scope),
       notes = List<String>.unmodifiable(notes);
  final String title;
  final List<PdfTableData> tables;
  final List<String> scope, notes;
  final bool landscape, receipt;

  /// For simple exports, the last table is the detail list. PDF retains all tables.
  final bool xlsxListOnly;
  final PdfTrendData? trend;
}

final class PdfTrendPoint {
  const PdfTrendPoint(
    this.period,
    this.revenue,
    this.expense,
    this.revenueLabel,
    this.expenseLabel,
  );
  final String period, revenueLabel, expenseLabel;
  final int revenue, expense;
}

final class PdfTrendData {
  PdfTrendData(
    this.title,
    this.revenue,
    this.expenses,
    List<PdfTrendPoint> points,
  ) : points = List<PdfTrendPoint>.unmodifiable(points);
  final String title, revenue, expenses;
  final List<PdfTrendPoint> points;
}

final class PdfSnapshot {
  const PdfSnapshot({
    required this.content,
    required this.businessName,
    required this.identity,
    required this.generated,
    required this.pageLabel,
    required this.emptyLabel,
    required this.characterNote,
    this.logo,
    this.receiptFooter = '',
  });
  final PdfContent content;
  final String businessName,
      generated,
      pageLabel,
      emptyLabel,
      characterNote,
      receiptFooter;
  final List<String> identity;
  final Uint8List? logo;
}

/// Deliberate limit: an oversized export must be narrowed, never truncated.
const pdfRecordLimit = 2000;

final class PdfLimitException implements Exception {
  const PdfLimitException();
}

const _ink = PdfColor.fromInt(0xff202923);
const _muted = PdfColor.fromInt(0xff526158);
const _rule = PdfColor.fromInt(0xffd9e0da);
const _stripe = PdfColor.fromInt(0xfff4f6f4);

PdfPageFormat documentFormat(PdfContent data) =>
    data.landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;

final class PdfRenderRequest {
  const PdfRenderRequest(this.snapshot, this.fonts);
  final PdfSnapshot snapshot;
  final PdfFontData fonts;
}

/// Render once in a worker isolate. Both saving and printing reuse these bytes.
Future<Uint8List> renderPdf(PdfRenderRequest request) async {
  final snapshot = request.snapshot;
  final data = snapshot.content;
  if (data.tables.any((t) => t.values.length > pdfRecordLimit)) {
    throw const PdfLimitException();
  }
  final format = documentFormat(data);
  const margin = 34.0;
  final width = format.width - 2 * margin;
  final typography = PdfTypography(request.fonts);
  final regular = pw.Font.ttf(request.fonts.regular);
  final bold = pw.Font.ttf(request.fonts.bold);
  // Headers and footers can be built after the page body. Account for their
  // missing characters before deciding whether to add the explanatory note.
  typography.safeText(snapshot.generated);
  typography.safeText(snapshot.pageLabel);
  typography.safeText(snapshot.emptyLabel);
  final safeName = typography.safeText(snapshot.businessName);
  String shortName(int limit) {
    if (safeName.length <= limit) {
      return safeName;
    }
    final prefix = StringBuffer();
    for (final rune in snapshot.businessName.runes) {
      final glyph = typography.safeText(String.fromCharCode(rune));
      if (prefix.length + glyph.length + 3 > limit) {
        break;
      }
      prefix.write(glyph);
    }
    return '$prefix...';
  }

  final logo = snapshot.logo == null ? null : pw.MemoryImage(snapshot.logo!);
  final document = pw.Document(
    title: typography.safeText(data.title),
    author: typography.safeText(snapshot.businessName),
    creator: 'Mikiosk',
    theme: pw.ThemeData.withFont(
      base: regular,
      bold: bold,
      italic: regular,
      boldItalic: bold,
    ),
  );
  pw.Text text(
    String value, {
    double size = 10,
    bool strong = false,
    PdfColor color = _ink,
    double? available,
  }) => pw.Text(
    typography.wrap(value, available ?? width, size, strong: strong),
    style: pw.TextStyle(
      font: strong ? bold : regular,
      fontSize: size,
      color: color,
    ),
  );
  pw.Widget table(PdfTableData section) {
    final sum = section.weights.reduce((a, b) => a + b);
    final widths = section.weights.map((w) => width * w / sum).toList();
    pw.Widget cell(String value, int i, {bool header = false}) => pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      alignment: section.numeric.contains(i)
          ? pw.Alignment.topRight
          : pw.Alignment.topLeft,
      child: pw.Text(
        value,
        textAlign: section.numeric.contains(i)
            ? pw.TextAlign.right
            : pw.TextAlign.left,
        style: pw.TextStyle(
          font: header ? bold : regular,
          fontSize: 9,
          color: header ? PdfColors.white : _ink,
        ),
      ),
    );
    final tableRows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _ink),
        children: [
          for (var i = 0; i < widths.length; i++)
            cell(
              typography.wrap(
                section.headers[i],
                widths[i] - 12,
                9,
                strong: true,
              ),
              i,
              header: true,
            ),
        ],
      ),
    ];
    for (var row = 0; row < section.values.length; row++) {
      final lines = [
        for (var i = 0; i < widths.length; i++)
          typography
              .wrap(section.values[row][i].toString(), widths[i] - 12, 9)
              .split('\n'),
      ];
      final height = lines.fold<int>(0, (n, l) => l.length > n ? l.length : n);
      // A physical table row must always fit on a page. Long text continues
      // in rows with the same stripe, not clipped or shrunk to illegibility.
      for (var offset = 0; offset < height; offset += 6) {
        tableRows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: row.isEven ? _stripe : PdfColors.white,
            ),
            children: [
              for (var i = 0; i < widths.length; i++)
                cell(lines[i].skip(offset).take(6).join('\n'), i),
            ],
          ),
        );
        if (tableRows.length > 12000) {
          throw const PdfLimitException();
        }
      }
    }
    return pw.Table(
      columnWidths: {
        for (var i = 0; i < widths.length; i++)
          i: pw.FixedColumnWidth(widths[i]),
      },
      children: tableRows,
    );
  }

  Iterable<pw.Widget> flowingText(
    String value, {
    double size = 9,
    PdfColor color = _muted,
  }) sync* {
    final lines = typography.wrap(value, width, size).split('\n');
    for (var offset = 0; offset < lines.length; offset += 6) {
      yield pw.Text(
        lines.skip(offset).take(6).join('\n'),
        style: pw.TextStyle(font: regular, fontSize: size, color: color),
      );
    }
  }

  Iterable<pw.Widget> chart(PdfTrendData trend) sync* {
    if (trend.points.isEmpty) {
      return;
    }
    // Draw only twelve recent periods in the compact chart; the exact table
    // includes every period. Signed values share the same axis and scale.
    final points = trend.points
        .skip(trend.points.length > 12 ? trend.points.length - 12 : 0)
        .toList();
    var maximum = BigInt.one;
    for (final point in points) {
      for (final amount in [point.revenue, point.expense]) {
        final magnitude = BigInt.from(amount).abs();
        if (magnitude > maximum) {
          maximum = magnitude;
        }
      }
    }
    final anyNegative = points.any((p) => p.revenue < 0 || p.expense < 0);
    final barWidth = width - 100 - 175;
    pw.Widget bar(int value, PdfColor color) {
      final scaled =
          (BigInt.from(value).abs().toDouble() / maximum.toDouble()) *
          (anyNegative ? barWidth / 2 : barWidth);
      return pw.Container(
        width: barWidth,
        height: 8,
        color: _stripe,
        child: pw.Row(
          children: [
            if (anyNegative) ...[
              pw.Container(
                width: barWidth / 2,
                alignment: pw.Alignment.centerRight,
                child: pw.Container(
                  width: value < 0 ? scaled : 0,
                  height: 8,
                  color: color,
                ),
              ),
              pw.Container(
                width: barWidth / 2,
                alignment: pw.Alignment.centerLeft,
                child: pw.Container(
                  width: value > 0 ? scaled : 0,
                  height: 8,
                  color: color,
                ),
              ),
            ] else
              pw.Container(width: scaled, height: 8, color: color),
          ],
        ),
      );
    }

    yield text(trend.title, size: 13, strong: true);
    yield pw.SizedBox(height: 6);
    yield pw.Row(
      children: [
        pw.Container(width: 9, height: 9, color: _ink),
        pw.SizedBox(width: 5),
        text(trend.revenue, size: 9, available: width / 2 - 30),
        pw.SizedBox(width: 14),
        pw.Container(width: 9, height: 9, color: _muted),
        pw.SizedBox(width: 5),
        text(trend.expenses, size: 9, available: width / 2 - 30),
      ],
    );
    yield pw.SizedBox(height: 8);
    for (final point in points) {
      yield pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 90,
              child: text(point.period, size: 9, available: 90),
            ),
            pw.SizedBox(width: 10),
            pw.Column(
              children: [
                bar(point.revenue, _ink),
                pw.SizedBox(height: 5),
                bar(point.expense, _muted),
              ],
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  text(point.revenueLabel, size: 9, available: 165),
                  text(point.expenseLabel, size: 9, available: 165),
                ],
              ),
            ),
          ],
        ),
      );
    }
    yield pw.SizedBox(height: 12);
  }

  document.addPage(
    pw.MultiPage(
      pageFormat: format,
      margin: const pw.EdgeInsets.all(margin),
      maxPages: 2000,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Column(
              children: [
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: text(
                        shortName(80),
                        strong: true,
                        size: 10,
                        available: width - 85,
                      ),
                    ),
                    text('Mikiosk', size: 9, color: _muted, available: 80),
                  ],
                ),
                pw.Divider(color: _rule),
                pw.SizedBox(height: 5),
              ],
            ),
      footer: (context) => pw.Column(
        children: [
          pw.Divider(color: _rule),
          pw.Row(
            children: [
              pw.Expanded(
                child: text(
                  snapshot.generated,
                  size: 8,
                  color: _muted,
                  available: width - 105,
                ),
              ),
              text(
                '${snapshot.pageLabel} ${context.pageNumber} / ${context.pagesCount}',
                size: 8,
                color: _muted,
                available: 100,
              ),
            ],
          ),
        ],
      ),
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logo != null) ...[
              pw.Image(logo, width: 60, height: 60, fit: pw.BoxFit.contain),
              pw.SizedBox(width: 14),
            ],
            pw.Expanded(
              child: text(
                shortName(160),
                size: 18,
                strong: true,
                available: width - (logo == null ? 0 : 74),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 5),
        if (safeName.length > 160) ...flowingText(snapshot.businessName),
        for (final line in snapshot.identity) ...flowingText(line),
        pw.SizedBox(height: 18),
        text(data.title, size: 23, strong: true),
        pw.SizedBox(height: 7),
        for (final line in data.scope) ...flowingText(line, size: 10),
        pw.SizedBox(height: 14),
        for (var index = 0; index < data.tables.length; index++) ...[
          text(data.tables[index].title, size: 13, strong: true),
          pw.SizedBox(height: 6),
          if (data.tables[index].values.isEmpty)
            text(snapshot.emptyLabel, color: _muted)
          else
            table(data.tables[index]),
          pw.SizedBox(height: 16),
          if (index == 0 && data.trend != null) ...chart(data.trend!),
        ],
        for (final note in data.notes) ...[
          ...flowingText(note),
          pw.SizedBox(height: 4),
        ],
        if (snapshot.receiptFooter.isNotEmpty)
          ...flowingText(snapshot.receiptFooter),
        if (typography.hadUnsupported)
          text(snapshot.characterNote, size: 8, color: _muted),
      ],
    ),
  );
  return document.save();
}
