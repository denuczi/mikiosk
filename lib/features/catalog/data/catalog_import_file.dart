import 'dart:convert';
import 'dart:typed_data';

import 'package:excel_community/excel_community.dart';

import '../../../core/domain/quantity.dart';
import '../domain/bulk_catalog.dart';
import '../domain/catalog_models.dart';
import 'xlsx_import_guard.dart';

const catalogImportByteLimit = 2 * 1024 * 1024;
const catalogImportHeaders = [
  'name',
  'price',
  'barcode',
  'cost',
  'stock',
  'unit',
];

Uint8List buildCatalogImportTemplate() {
  final workbook = Excel.createExcel();
  workbook.tables.values.single.appendRow(
    catalogImportHeaders.map<CellValue>(TextCellValue.new).toList(),
  );
  final bytes = workbook.encode();
  if (bytes == null || bytes.isEmpty) {
    throw StateError('Template encoding failed');
  }
  return Uint8List.fromList(bytes);
}

const _columns = {'name', 'price', 'barcode', 'cost', 'stock', 'unit'};

/// Runs in an isolate. Files use explicit machine-readable headers and decimal
/// amounts without grouping. No formulas, links or macros are evaluated.
List<ImportProductRow> parseCatalogImport((Uint8List, String) request) {
  final (bytes, extension) = request;
  if (bytes.isEmpty || bytes.length > catalogImportByteLimit) {
    throw const FormatException('Invalid file size');
  }
  final List<List<String>> rows;
  if (extension == 'csv') {
    var text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    // The canonical header contains no quotes with delimiters inside them.
    final header = text.split(RegExp(r'[\r\n]')).first;
    rows = _parseCsv(text, header.contains(';') ? ';' : ',');
  } else if (extension == 'xlsx') {
    validateCatalogWorkbook(bytes);
    rows = _parseWorkbook(bytes);
  } else {
    throw const FormatException('Unsupported file extension');
  }
  if (rows.isEmpty) {
    throw const FormatException('Missing header');
  }
  final headers = rows.first.map((v) => v.trim().toLowerCase()).toList();
  // Trailing empty spreadsheet cells are immaterial, not extra fields.
  while (headers.isNotEmpty && headers.last.isEmpty) {
    headers.removeLast();
  }
  if (headers.toSet().length != headers.length ||
      headers.any((v) => !_columns.contains(v)) ||
      !headers.contains('name') ||
      !headers.contains('price')) {
    throw const FormatException('Invalid columns');
  }
  final result = <ImportProductRow>[];
  for (var i = 1; i < rows.length; i++) {
    final row = rows[i];
    if (row.every((v) => v.trim().isEmpty)) continue;
    if (row.skip(headers.length).any((v) => v.trim().isNotEmpty)) {
      throw const FormatException('Unexpected column');
    }
    String field(String name) {
      final index = headers.indexOf(name);
      return index < 0 || index >= row.length ? '' : row[index].trim();
    }

    final unit = field('unit');
    result.add(
      ImportProductRow(
        i + 1,
        ProductInput(
          name: field('name'),
          price: field('price'),
          barcode: field('barcode'),
          cost: field('cost'),
          stock: field('stock').isEmpty ? '0' : field('stock'),
          unit: unit.isEmpty ? QuantityUnit.each : QuantityUnit.fromCode(unit),
        ),
      ),
    );
  }
  if (result.isEmpty || result.length > bulkCatalogLimit) {
    throw const FormatException('Invalid row count');
  }
  return result;
}

List<List<String>> _parseCsv(String text, String delimiter) {
  final rows = <List<String>>[];
  var row = <String>[];
  var field = StringBuffer();
  var quoted = false;
  var closed = false;
  void endField() {
    row.add(field.toString());
    if (row.length > 16) {
      throw const FormatException('Too many columns');
    }
    field = StringBuffer();
    closed = false;
  }

  void endRow() {
    endField();
    rows.add(row);
    if (rows.length > bulkCatalogLimit + 1) {
      throw const FormatException('Too many rows');
    }
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
          closed = true;
        }
      } else {
        field.write(c);
      }
    } else if (c == delimiter) {
      endField();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
    } else if (c == '"' && field.isEmpty && !closed) {
      quoted = true;
    } else if (closed || c == '"') {
      throw const FormatException('Invalid CSV quoting');
    } else {
      field.write(c);
    }
    if (field.length > 512) {
      throw const FormatException('Cell too long');
    }
  }
  if (quoted) {
    throw const FormatException('Unclosed CSV field');
  }
  if (row.isNotEmpty || field.isNotEmpty || closed) {
    endRow();
  }
  return rows;
}

List<List<String>> _parseWorkbook(Uint8List bytes) {
  final excel = Excel.decodeBytes(bytes);
  if (excel.tables.length != 1) {
    throw const FormatException('Use a workbook with one worksheet');
  }
  final sheet = excel.tables.values.single;
  if (sheet.maxRows > bulkCatalogLimit + 1 || sheet.maxColumns > 16) {
    throw const FormatException('Worksheet too large');
  }
  final result = <List<String>>[];
  int? barcodeColumn;
  for (final row in sheet.rows) {
    final cells = <String>[];
    for (var i = 0; i < row.length; i++) {
      final value = row[i]?.value;
      // A numeric barcode may have lost leading zeroes in Excel.
      final text = switch (value) {
        null => '',
        TextCellValue() => value.value.toString(),
        IntCellValue() when i != barcodeColumn => _integerCell(value.value),
        DoubleCellValue() when i != barcodeColumn => _decimalCell(value.value),
        _ => throw const FormatException('Unsupported cell type'),
      };
      if (text.length > 512) {
        throw const FormatException('Cell too long');
      }
      cells.add(text);
    }
    if (result.isEmpty) {
      final index = cells.indexWhere(
        (v) => v.trim().toLowerCase() == 'barcode',
      );
      if (index >= 0) barcodeColumn = index;
    }
    result.add(cells);
  }
  return result;
}

String _integerCell(int value) {
  if (value < -999999999999999 || value > 999999999999999) {
    throw const FormatException('Unsafe spreadsheet numeric precision');
  }
  return value.toString();
}

String _decimalCell(double value) {
  // XLSX numeric cells are IEEE 754. Reject scientific notation and excessive
  // precision instead of rounding to a different commercial amount.
  final text = value.toString();
  if (!RegExp(r'^-?\d+(?:\.\d+)?$').hasMatch(text) ||
      text
              .replaceAll(RegExp(r'[^0-9]'), '')
              .replaceFirst(RegExp(r'^0+'), '')
              .replaceFirst(RegExp(r'0+$'), '')
              .length >
          15 ||
      value.abs() > 999999999999999) {
    throw const FormatException('Unsupported numeric cell');
  }
  if (text.contains('.')) {
    return text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}
