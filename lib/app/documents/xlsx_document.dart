import 'dart:typed_data';

import 'package:excel_community/excel_community.dart';

import '../../core/domain/money.dart';
import '../../core/domain/quantity.dart';
import 'document_value.dart';
import 'pdf_document.dart';

/// Excel's numeric precision is limited to 15 significant decimal digits.
/// Refuse unsafe exports rather than silently rounding money.
final class XlsxPrecisionException implements Exception {
  const XlsxPrecisionException();
}

final class XlsxRequest {
  const XlsxRequest(
    this.snapshot, {
    required this.summary,
    required this.currency,
    required this.unit,
    required this.unknown,
    required this.unitLabels,
  });
  final PdfSnapshot snapshot;
  final String summary, currency, unit, unknown;
  final Map<QuantityUnit, String> unitLabels;
}

const _maxExact = 999999999999999;
void _guard(int n) {
  if (n > _maxExact || n < -_maxExact) {
    throw const XlsxPrecisionException();
  }
}

String _name(String title, Set<String> used) {
  final safe = title.replaceAll(RegExp(r"[\\/\?\*\[\]:']"), ' ').trim();
  final chars = (safe.isEmpty ? 'Data' : safe).runes.toList();
  var base = '';
  for (final rune in chars) {
    final next = String.fromCharCode(rune);
    if (base.length + next.length > 26) {
      break;
    }
    base += next;
  }
  var name = base;
  for (var i = 2; used.contains(name.toLowerCase()); i++) {
    name = '$base $i';
  }
  used.add(name.toLowerCase());
  return name;
}

String _column(int index) {
  var n = index + 1;
  var result = '';
  while (n > 0) {
    n--;
    result = String.fromCharCode(65 + n % 26) + result;
    n ~/= 26;
  }
  return result;
}

String _numberFormat(int digits) =>
    digits == 0 ? '#,##0' : '#,##0.${List.filled(digits, '0').join()}';

/// Values are written explicitly. No user-supplied value is a formula.
Uint8List renderXlsx(XlsxRequest request) {
  final snapshot = request.snapshot;
  final workbook = Excel.createExcel();
  final used = <String>{};
  final content = snapshot.content;
  final tables = content.xlsxListOnly && content.tables.isNotEmpty
      ? [content.tables.last]
      : content.tables;
  final firstName = _name(
    tables.isEmpty ? request.summary : tables.first.title,
    used,
  );
  workbook.rename('Sheet1', firstName);
  final header = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('FFFFFF'),
    backgroundColorHex: ExcelColor.fromHexString('203C2B'),
    textWrapping: TextWrapping.WrapText,
  );
  final body = CellStyle(textWrapping: TextWrapping.WrapText);
  final stripe = CellStyle(
    textWrapping: TextWrapping.WrapText,
    backgroundColorHex: ExcelColor.fromHexString('F0F4F0'),
  );
  final styles = <(bool, String), CellStyle>{};
  final integerStyles = <bool, CellStyle>{};
  final dateStyles = <bool, CellStyle>{};
  CellIndex index(int row, int col) =>
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row);
  void text(Sheet sheet, int row, int col, String value, CellStyle style) {
    // Excel limits individual cells to 32,767 characters. Reject, never truncate.
    if (value.length > 32767) {
      throw const PdfLimitException();
    }
    sheet.updateCell(index(row, col), TextCellValue(value), cellStyle: style);
  }

  for (var tableIndex = 0; tableIndex < tables.length; tableIndex++) {
    final table = tables[tableIndex];
    if (table.values.length > pdfRecordLimit) {
      throw const PdfLimitException();
    }
    final name = tableIndex == 0 ? firstName : _name(table.title, used);
    final sheet = workbook[name];
    final cols = <(int, String?)>[];
    final dataColumns = <int>[];
    for (var c = 0; c < table.headers.length; c++) {
      dataColumns.add(cols.length);
      cols.add((c, null));
      if (table.values.any(
        (r) =>
            r[c] is DocumentValue && (r[c] as DocumentValue).currency != null,
      )) {
        cols.add((c, request.currency));
      }
      if (table.values.any(
        (r) => r[c] is DocumentValue && (r[c] as DocumentValue).unit != null,
      )) {
        cols.add((c, request.unit));
      }
    }
    for (var c = 0; c < cols.length; c++) {
      final (source, extra) = cols[c];
      text(
        sheet,
        0,
        c,
        extra == null
            ? table.headers[source]
            : '${table.headers[source]} · $extra',
        header,
      );
      sheet.setColumnWidth(
        c,
        extra != null
            ? 17
            : (table.weights[source] * 18).clamp(16.0, 48.0).toDouble(),
      );
    }
    sheet.setRowHeight(0, 42);
    sheet.frozenRows = 1;
    for (var r = 0; r < table.values.length; r++) {
      final shaded = r.isOdd;
      final style = shaded ? stripe : body;
      var lines = 1;
      for (var col = 0; col < table.headers.length; col++) {
        final width = (table.weights[col] * 18).clamp(16.0, 48.0).toInt();
        final label = table.values[r][col].toString();
        final count = label
            .split('\n')
            .fold<int>(0, (sum, part) => sum + 1 + part.length ~/ (width - 2));
        if (count > lines) {
          lines = count;
        }
      }
      sheet.setRowHeight(r + 1, (18.0 * lines).clamp(18.0, 408.0).toDouble());
      for (var c = 0; c < cols.length; c++) {
        final (source, extra) = cols[c];
        final cell = table.values[r][source];
        if (extra != null) {
          if (cell is DocumentValue) {
            text(
              sheet,
              r + 1,
              c,
              extra == request.currency
                  ? cell.currency?.code ?? ''
                  : cell.unit == null
                  ? ''
                  : request.unitLabels[cell.unit]!,
              style,
            );
          }
          continue;
        }
        final value = cell is DocumentValue ? cell.value : cell;
        final at = index(r + 1, c);
        if (value == null) {
          // Blank unknown values, never numeric zero. Do not invent missing values.
          continue;
        }
        if (value is Money) {
          _guard(value.minorUnits);
          final digits = value.currency.fractionDigits;
          final scale = [1, 10, 100, 1000][digits];
          final format = _numberFormat(digits);
          sheet.updateCell(
            at,
            DoubleCellValue(value.minorUnits / scale),
            cellStyle: styles.putIfAbsent(
              (shaded, format),
              () => style.copyWith(
                numberFormat: CustomNumericNumFormat(formatCode: format),
                horizontalAlignVal: HorizontalAlign.Right,
              ),
            ),
          );
        } else if (value is int) {
          _guard(value);
          final unit = cell is DocumentValue ? cell.unit : null;
          if (unit != null && unit.scale != 1) {
            final format = _numberFormat(3);
            sheet.updateCell(
              at,
              DoubleCellValue(value / unit.scale),
              cellStyle: styles.putIfAbsent(
                (shaded, format),
                () => style.copyWith(
                  numberFormat: CustomNumericNumFormat(formatCode: format),
                  horizontalAlignVal: HorizontalAlign.Right,
                ),
              ),
            );
          } else {
            sheet.updateCell(
              at,
              IntCellValue(value),
              cellStyle: integerStyles.putIfAbsent(
                shaded,
                () => style.copyWith(horizontalAlignVal: HorizontalAlign.Right),
              ),
            );
          }
        } else if (value is DateTime) {
          if (value.year < 1900 || value.year > 9999) {
            text(sheet, r + 1, c, value.toIso8601String(), style);
          } else {
            sheet.updateCell(
              at,
              DateTimeCellValue(
                year: value.year,
                month: value.month,
                day: value.day,
                hour: value.hour,
                minute: value.minute,
                second: value.second,
              ),
              cellStyle: dateStyles.putIfAbsent(
                shaded,
                () => style.copyWith(
                  numberFormat: CustomDateTimeNumFormat(
                    formatCode: 'yyyy-mm-dd hh:mm:ss',
                  ),
                ),
              ),
            );
          }
        } else {
          text(sheet, r + 1, c, value.toString(), style);
        }
      }
    }
    if (table.values.isNotEmpty) {
      sheet.setAutoFilter(
        index(0, 0),
        index(table.values.length, cols.length - 1),
      );
    }
    // The business trend table is the final table and uses the selected currency.
    if (snapshot.content.trend != null &&
        identical(table, snapshot.content.tables.last) &&
        table.values.isNotEmpty &&
        dataColumns.length == 3) {
      final end = table.values.length + 1;
      final start = end > 13 ? end - 11 : 2;
      String range(int col) =>
          "'$name'!\$${_column(col)}\$$start:\$${_column(col)}\$$end";
      sheet.addChart(
        ColumnChart(
          title: snapshot.content.trend!.title,
          series: [
            for (var c = 1; c < 3; c++)
              ChartSeries(
                name: table.headers[c],
                categoriesRange: range(dataColumns.first),
                valuesRange: range(dataColumns[c]),
              ),
          ],
          anchor: ChartAnchor.at(
            column: cols.length + 1,
            row: 1,
            width: 10,
            height: 15,
          ),
          showLegend: true,
        ),
      );
    }
  }
  if (!content.xlsxListOnly) {
    final summaryName = tables.isEmpty
        ? firstName
        : _name(request.summary, used);
    final summary = workbook[summaryName];

    summary.setColumnWidth(0, 72);
    summary.setColumnWidth(1, 24);
    summary.setRowHeight(0, 32);
    summary.setRowHeight(1, 32);
    text(summary, 0, 0, snapshot.businessName, header);
    text(summary, 1, 0, snapshot.content.title, header);
    var row = 2;
    for (final value in [
      ...snapshot.identity,
      snapshot.generated,
      ...snapshot.content.scope,
      ...snapshot.content.notes,
      if (snapshot.receiptFooter.isNotEmpty) snapshot.receiptFooter,
    ]) {
      text(summary, row, 0, value, body);
      summary.setRowHeight(
        row++,
        (18.0 * (1 + value.length ~/ 60)).clamp(18.0, 408.0).toDouble(),
      );
    }
    if (snapshot.logo case final logo?) {
      // PNG IHDR dimensions preserve aspect ratio without decoding a second bitmap.
      if (logo.length >= 24) {
        final data = ByteData.sublistView(logo);
        final width = data.getUint32(16);
        final height = data.getUint32(20);
        if (width > 0 && height > 0 && width <= 512 && height <= 512) {
          final longest = width > height ? width : height;
          summary.addImage(
            ExcelImage(
              imageBytes: logo,
              imageType: ExcelImageType.png,
              anchor: ImageAnchor.fromPixels(
                column: 1,
                row: 0,
                widthPixels: (100 * width / longest)
                    .round()
                    .clamp(1, 100)
                    .toInt(),
                heightPixels: (100 * height / longest)
                    .round()
                    .clamp(1, 100)
                    .toInt(),
              ),
            ),
          );
        }
      }
    }
  }
  workbook.setDefaultSheet(firstName);
  final bytes = workbook.encode();
  if (bytes == null || bytes.isEmpty) {
    throw StateError('XLSX encoding failed');
  }
  return Uint8List.fromList(bytes);
}
