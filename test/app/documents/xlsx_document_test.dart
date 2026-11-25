import 'package:excel_community/excel_community.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/documents/document_value.dart';
import 'package:mikiosk/app/documents/pdf_document.dart';
import 'package:mikiosk/app/documents/xlsx_document.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';

XlsxRequest request(List<List<Object>> rows) => XlsxRequest(
  PdfSnapshot(
    content: PdfContent('Products', [
      PdfTableData('Products', ['Code', 'Amount', 'Stock', 'Date'], rows),
    ]),
    businessName: 'Shop',
    identity: const [],
    generated: 'Today',
    pageLabel: 'Page',
    emptyLabel: 'Empty',
    characterNote: '',
  ),
  summary: 'Summary',
  currency: 'Currency',
  unit: 'Unit',
  unknown: 'Blank means unavailable',
);

void main() {
  test('simple lists open directly on the only data sheet', () {
    final base = request([
      [
        '00123',
        DocumentValue('USD 12.34', Money(1234, Currency('USD', 2))),
        const DocumentValue('2.5 kg', 2500, unit: QuantityUnit.kilogram),
        '',
      ],
    ]);
    final snapshot = PdfSnapshot(
      content: PdfContent(
        'Products',
        [
          PdfTableData(
            'Totals',
            ['Indicator', 'Value'],
            [
              ['Count', 1],
            ],
          ),
          base.snapshot.content.tables.single,
        ],
        xlsxListOnly: true,
        notes: ['Not part of the list'],
      ),
      businessName: 'Shop',
      identity: const [],
      generated: 'Today',
      pageLabel: 'Page',
      emptyLabel: 'Empty',
      characterNote: '',
    );
    final result = Excel.decodeBytes(
      renderXlsx(
        XlsxRequest(
          snapshot,
          summary: 'Summary',
          currency: 'Currency',
          unit: 'Unit',
          unknown: 'Note',
        ),
      ),
    );
    expect(result.tables.keys, ['Products']);
    final sheet = result['Products'];
    expect(
      sheet.cell(CellIndex.indexByString('A1')).value,
      TextCellValue('Code'),
    );
    expect(
      sheet.cell(CellIndex.indexByString('A2')).value,
      TextCellValue('00123'),
    );
    expect(
      sheet.cell(CellIndex.indexByString('B2')).value,
      DoubleCellValue(12.34),
    );
    expect(snapshot.content.tables.length, 2); // PDF data remains unchanged.
  });

  test('empty list keeps the header without creating an extra sheet', () {
    final base = request([]);
    final snapshot = PdfSnapshot(
      content: PdfContent('Products', [
        PdfTableData('Products', ['Code', 'Name'], []),
      ], xlsxListOnly: true),
      businessName: 'Shop',
      identity: const [],
      generated: 'Today',
      pageLabel: 'Page',
      emptyLabel: 'Empty',
      characterNote: '',
    );
    final result = Excel.decodeBytes(
      renderXlsx(
        XlsxRequest(
          snapshot,
          summary: base.summary,
          currency: base.currency,
          unit: base.unit,
          unknown: base.unknown,
        ),
      ),
    );
    expect(result.tables.keys, ['Products']);
    expect(
      result['Products'].cell(CellIndex.indexByString('A1')).value,
      TextCellValue('Code'),
    );
  });

  test('complex reports start with data and keep context last', () {
    final result = Excel.decodeBytes(
      renderXlsx(
        request([
          [
            'ID',
            DocumentValue('USD 1.00', Money(100, Currency('USD', 2))),
            1,
            '',
          ],
        ]),
      ),
    );
    expect(result.tables.keys, ['Products', 'Summary']);
  });

  test('native cells, exact identifiers, formula-like strings and separate currencies', () {
    final bytes = renderXlsx(
      request([
        [
          '001234567890123456',
          DocumentValue('USD 12.34', Money(1234, Currency('USD', 2))),
          const DocumentValue('2.5 kg', 2500, unit: QuantityUnit.kilogram),
          DocumentValue('Date', DateTime(2026, 11, 25, 14, 30)),
        ],
        [
          '=1+1',
          const DocumentValue('Unknown', null),
          const DocumentValue('1 pc', 1, unit: QuantityUnit.each),
          '',
        ],
      ]),
    );
    final workbook = Excel.decodeBytes(bytes);
    final sheet = workbook['Products'];
    CellValue? value(String address) =>
        sheet.cell(CellIndex.indexByString(address)).value;
    expect(value('A2'), TextCellValue('001234567890123456'));
    expect(value('A3'), TextCellValue('=1+1'));
    expect(value('B2'), DoubleCellValue(12.34));
    expect(value('C2'), TextCellValue('USD'));
    expect(value('B3'), isNull);
    expect(value('D2'), DoubleCellValue(2.5));
    expect(value('E2'), TextCellValue('kilogram'));
    expect(value('F2'), isA<DateTimeCellValue>());
    expect(sheet.frozenRows, 1);
  });
  test('rejects amounts outside safe Excel precision', () {
    expect(
      () => renderXlsx(
        request([
          [
            'ID',
            DocumentValue('Large', Money(1000000000000000, Currency('USD', 2))),
            1,
            '',
          ],
        ]),
      ),
      throwsA(isA<XlsxPrecisionException>()),
    );
  });
  test('PDF labels are unchanged by typed values', () {
    final table = request([
      ['ID', DocumentValue('USD 1.00', Money(100, Currency('USD', 2))), 1, ''],
    ]).snapshot.content.tables.single;
    expect(table.rows.single, ['ID', 'USD 1.00', '1', '']);
  });
}
