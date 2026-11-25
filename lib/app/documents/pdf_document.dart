import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Immutable, presentation-ready data shared by the preview and final export.
/// No database connections or Flutter objects cross the rendering isolate.
final class PdfTableData {
  PdfTableData(
    this.title,
    List<String> headers,
    List<List<String>> rows, {
    List<double>? weights,
    Set<int> numeric = const {},
  }) : headers = List<String>.unmodifiable(headers),
       rows = List<List<String>>.unmodifiable(
         rows.map(List<String>.unmodifiable),
       ),
       weights = List<double>.unmodifiable(
         weights ?? List<double>.filled(headers.length, 1.0),
       ),
       numeric = Set<int>.unmodifiable(numeric) {
    if (headers.isEmpty ||
        this.weights.length != headers.length ||
        this.weights.any((w) => !w.isFinite || w <= 0) ||
        this.rows.any((r) => r.length != headers.length)) {
      throw ArgumentError('Invalid document table');
    }
  }
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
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
  }) : tables = List<PdfTableData>.unmodifiable(tables),
       scope = List<String>.unmodifiable(scope),
       notes = List<String>.unmodifiable(notes);
  final String title;
  final List<PdfTableData> tables;
  final List<String> scope, notes;
  final bool landscape, receipt;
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

/// PDF standard Helvetica has Latin coverage; preserve unsupported characters
/// as explicit Unicode escapes instead of silently printing missing glyphs.
String pdfSafeText(String value) => String.fromCharCodes(
  value.runes.expand((r) {
    if (r == 10 || r == 13 || r == 9) {
      return [32];
    }
    if (r >= 32 && r <= 126 || r >= 160 && r <= 255) {
      return [r];
    }
    if (r == 0x2013 || r == 0x2014 || r == 0x2212) {
      return [45];
    }
    if (r == 0x2026) {
      return [46, 46, 46];
    }
    if (r == 0x2019 || r == 0x2018) {
      return [39];
    }
    if (r == 0x201c || r == 0x201d) {
      return [34];
    }
    return '[U+${r.toRadixString(16).toUpperCase()}]'.codeUnits;
  }),
);

/// Break even a single long barcode, email or URL. Conservative line width
/// keeps cells bounded independently of PDF viewer font substitution.
String pdfWrapText(String input, int capacity) {
  if (capacity < 1) {
    throw ArgumentError.value(capacity);
  }
  final text = pdfSafeText(input);
  final lines = <String>[];
  var remaining = text;
  while (remaining.length > capacity) {
    final space = remaining.lastIndexOf(' ', capacity);
    final end = space > capacity ~/ 2 ? space : capacity;
    lines.add(remaining.substring(0, end));
    remaining = remaining.substring(end).trimLeft();
  }
  lines.add(remaining);
  return lines.join('\n');
}

/// Conservative glyph widths for standard Helvetica (in em). Financial
/// digits stay together whenever possible, while wide letters wrap safely.
String pdfWrapForWidth(String input, double width, double fontSize) {
  if (width <= 0 || fontSize <= 0) {
    throw ArgumentError('Invalid text width');
  }
  final value = pdfSafeText(input);
  double glyph(int unit) {
    if (unit >= 48 && unit <= 57) {
      return .60;
    }
    if (unit == 32 || unit == 160) {
      return .35;
    }
    if (const [44, 46, 58, 59, 39, 45, 47, 40, 41].contains(unit)) {
      return .46;
    }
    if (unit == 77 || unit == 87 || unit == 109 || unit == 119) {
      return 1.03;
    }
    return .94;
  }

  final limit = width / fontSize;
  final lines = <String>[];
  var start = 0;
  while (start < value.length) {
    var end = start;
    var used = 0.0;
    var space = -1;
    while (end < value.length) {
      final next = glyph(value.codeUnitAt(end));
      if (end > start && used + next > limit) {
        break;
      }
      used += next;
      if (value.codeUnitAt(end) == 32) {
        space = end;
      }
      end++;
    }
    if (end < value.length &&
        space > start &&
        space - start >= (end - start) ~/ 2) {
      end = space;
    }
    lines.add(value.substring(start, end));
    start = end;
    while (start < value.length && value.codeUnitAt(start) == 32) {
      start++;
    }
  }
  return lines.join('\n');
}

PdfPageFormat documentFormat(PdfContent data) =>
    data.landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;

/// Render once in a worker isolate. Both saving and printing reuse these bytes.
Future<Uint8List> renderPdf(PdfSnapshot snapshot) async {
  final data = snapshot.content;
  if (data.tables.any((t) => t.rows.length > pdfRecordLimit)) {
    throw const PdfLimitException();
  }
  final format = documentFormat(data);
  const margin = 34.0;
  final width = format.width - 2 * margin;
  final regular = pw.Font.helvetica();
  final bold = pw.Font.helveticaBold();
  final logo = snapshot.logo == null ? null : pw.MemoryImage(snapshot.logo!);
  final document = pw.Document(
    title: pdfSafeText(data.title),
    author: pdfSafeText(snapshot.businessName),
    creator: 'Mikiosk',
  );
  pw.Text text(
    String value, {
    double size = 10,
    bool strong = false,
    PdfColor color = _ink,
    double? available,
  }) => pw.Text(
    pdfWrapForWidth(value, available ?? width, size),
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
              pdfWrapForWidth(section.headers[i], widths[i] - 12, 9),
              i,
              header: true,
            ),
        ],
      ),
    ];
    for (var row = 0; row < section.rows.length; row++) {
      final lines = [
        for (var i = 0; i < widths.length; i++)
          pdfWrapForWidth(section.rows[row][i], widths[i] - 12, 9).split('\n'),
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
    final lines = pdfWrapForWidth(value, width, size).split('\n');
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
                        pdfSafeText(snapshot.businessName).length > 80
                            ? '${pdfSafeText(snapshot.businessName).substring(0, 80)}...'
                            : snapshot.businessName,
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
                pdfSafeText(snapshot.businessName).length > 160
                    ? '${pdfSafeText(snapshot.businessName).substring(0, 160)}...'
                    : snapshot.businessName,
                size: 18,
                strong: true,
                available: width - (logo == null ? 0 : 74),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 5),
        if (pdfSafeText(snapshot.businessName).length > 160)
          ...flowingText(snapshot.businessName),
        for (final line in snapshot.identity) ...flowingText(line),
        pw.SizedBox(height: 18),
        text(data.title, size: 23, strong: true),
        pw.SizedBox(height: 7),
        for (final line in data.scope) ...flowingText(line, size: 10),
        pw.SizedBox(height: 14),
        for (var index = 0; index < data.tables.length; index++) ...[
          text(data.tables[index].title, size: 13, strong: true),
          pw.SizedBox(height: 6),
          if (data.tables[index].rows.isEmpty)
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
        if ([
          snapshot.businessName,
          ...snapshot.identity,
          ...data.scope,
          ...data.notes,
          snapshot.receiptFooter,
          for (final table in data.tables) ...[
            ...table.headers,
            for (final row in table.rows) ...row,
          ],
        ].any((s) => pdfSafeText(s).contains('[U+')))
          text(snapshot.characterNote, size: 8, color: _muted),
      ],
    ),
  );
  return document.save();
}
