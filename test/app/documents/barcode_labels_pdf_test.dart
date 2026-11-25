import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/documents/barcode_label_source.dart';
import 'package:mikiosk/app/documents/barcode_labels_pdf.dart';
import 'package:mikiosk/app/documents/pdf_font_assets.dart';
import 'package:mikiosk/app/documents/pdf_typography.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/barcode_labels.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PdfFontData fonts;
  setUpAll(() async {
    fonts = await loadPdfFonts();
  });

  test(
    'vector PDF uses physical pages, skipped slots and complete codes',
    () async {
      final layout = BarcodeLabelLayout(
        paper: LabelPaper.a4,
        width: 70,
        height: 40,
        margin: 8,
        gap: 3,
        firstSlot: 12,
      );
      final job = BarcodeLabelJob(layout, [
        const BarcodeLabelEntry(
          productName: 'Café',
          code: 'MK12345678',
          copies: 1,
          name: 'Café São José',
        ),
        BarcodeLabelEntry(
          productName: 'Other',
          code: '4006381333931',
          copies: 1,
          name: List.filled(120, 'W').join(),
        ),
      ], fonts);
      final result = await renderBarcodeLabels(job);
      final raw = latin1.decode(result.bytes);
      expect(raw, startsWith('%PDF-'));
      expect(raw, contains('/FontFile2'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(raw).length, 2);
      expect(result.shortenedNames, isTrue);
      expect(job.pageCount, 2);
      expect(labelPageFormat(layout).width, closeTo(595.2756, .01));
    },
  );

  test(
    'roll PDF rejects an unreadable code instead of scaling it down',
    () async {
      final layout = BarcodeLabelLayout(
        paper: LabelPaper.roll,
        width: 25,
        height: 25,
        margin: 0,
        gap: 0,
      );
      final job = BarcodeLabelJob(layout, const [
        BarcodeLabelEntry(
          productName: 'Too long',
          code: 'MK12345678',
          copies: 1,
        ),
      ], fonts);
      await expectLater(
        renderBarcodeLabels(job),
        throwsA(
          isA<BarcodeLabelRenderException>().having(
            (error) => error.productName,
            'name',
            'Too long',
          ),
        ),
      );
    },
  );

  test('regular label prices use exact POS tax priority per selling unit', () {
    final item = CatalogItem(
      id: 'item',
      name: 'Coffee',
      price: Money(1001, Currency('USD', 2)),
      categoryId: 'category',
      barcode: 'MK12345678',
      isActive: true,
      rowVersion: 1,
      unit: QuantityUnit.pound,
    );
    const order = TaxRule(
      id: 'order',
      name: 'Tax',
      scope: TaxScope.order,
      mode: TaxMode.added,
      rateBasisPoints: 2100,
      active: true,
      rowVersion: 1,
    );
    const product = TaxRule(
      id: 'product',
      name: 'Included',
      scope: TaxScope.product,
      targetId: 'item',
      mode: TaxMode.included,
      rateBasisPoints: 1000,
      active: true,
      rowVersion: 1,
    );
    expect(regularLabelPrice(item, [order]).minorUnits, 1211);
    expect(regularLabelPrice(item, [order, product]).minorUnits, 1001);
    expect(regularLabelPrice(item, []).minorUnits, 1001);
  });
}
