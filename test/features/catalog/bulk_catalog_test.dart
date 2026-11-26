import 'dart:convert';
import 'dart:typed_data';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/data/catalog_import_file.dart';
import 'package:mikiosk/features/catalog/data/drift_bulk_catalog_repository.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/bulk_catalog.dart';
import 'package:mikiosk/features/catalog/domain/catalog_commands.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

void main() {
  final currency = Currency('USD', 2);
  List<ImportProductRow> csv(String text) =>
      parseCatalogImport((Uint8List.fromList(utf8.encode(text)), 'csv'));

  test('exact half-up percentages, fixed amounts, bounds and overflow', () {
    expect(
      const BulkPriceRule(
        BulkPriceMode.percentage,
        1000,
      ).apply(Money(105, currency)).minorUnits,
      116,
    );
    expect(
      const BulkPriceRule(
        BulkPriceMode.percentage,
        -1000,
      ).apply(Money(105, currency)).minorUnits,
      95,
    );
    expect(
      const BulkPriceRule(
        BulkPriceMode.fixed,
        -50,
      ).apply(Money(105, currency)).minorUnits,
      55,
    );
    expect(
      () => const BulkPriceRule(
        BulkPriceMode.fixed,
        -106,
      ).apply(Money(105, currency)),
      throwsFormatException,
    );
    expect(
      () => const BulkPriceRule(
        BulkPriceMode.fixed,
        1,
      ).apply(Money(9223372036854775807, currency)),
      throwsFormatException,
    );
  });

  test(
    'CSV preserves leading zeroes, quoted fields, BOM and comma decimals',
    () {
      final rows = csv(
        '\uFEFFname;price;barcode;stock\r\n"Tea; mint";4,50;00123;12\r\n',
      );
      expect(rows.single.input.name, 'Tea; mint');
      expect(rows.single.input.price, '4,50');
      expect(rows.single.input.barcode, '00123');
      expect(rows.single.input.stock, '12');
      expect(() => csv('name,price\n"Tea,4'), throwsFormatException);
      expect(() => csv('name,price,price\nTea,4,5'), throwsFormatException);
    },
  );

  test(
    'XLSX preserves text barcode and rejects numeric barcode and formulas',
    () {
      Uint8List workbook(CellValue barcode, CellValue price) {
        final excel = Excel.createExcel();
        final sheet = excel.tables.values.single;
        sheet.appendRow([
          TextCellValue('name'),
          TextCellValue('price'),
          TextCellValue('barcode'),
        ]);
        sheet.appendRow([TextCellValue('Tea'), price, barcode]);
        return Uint8List.fromList(excel.encode()!);
      }

      final rows = parseCatalogImport((
        workbook(TextCellValue('00123'), DoubleCellValue(4.5)),
        'xlsx',
      ));
      expect(rows.single.input.barcode, '00123');
      expect(rows.single.input.price, '4.5');
      expect(
        () => parseCatalogImport((
          workbook(IntCellValue(123), IntCellValue(4)),
          'xlsx',
        )),
        throwsFormatException,
      );
      expect(
        () => parseCatalogImport((
          workbook(TextCellValue('123'), FormulaCellValue('1+2')),
          'xlsx',
        )),
        throwsFormatException,
      );
      expect(
        () => parseCatalogImport((Uint8List(24), 'xlsx')),
        throwsFormatException,
      );
    },
  );

  group('bulk catalog persistence', () {
    late AppDatabase db;
    late DriftCatalogRepository catalog;
    late DriftBulkCatalogRepository bulk;
    late CatalogCommands commands;
    const device = 'b88a5525-974b-478c-a2dd-9b1b3b322777';
    const clock = SystemClock();
    const ids = UuidV7Generator();
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      catalog = DriftCatalogRepository(
        db,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      commands = CatalogCommands(
        repository: catalog,
        clock: clock,
        ids: ids,
        currency: currency,
        deviceId: device,
      );
      bulk = DriftBulkCatalogRepository(
        db,
        catalog,
        commands,
        currency,
        0,
        device,
        clock,
        access: const CommercialAccess.unprotected(),
      );
    });
    tearDown(() async => db.close());

    test('updates only chosen category and records prices without touching stock or cost', () async {
      await commands.addCategory('Food');
      final category = (await catalog.watchCategories().first).single;
      await commands.create(
        ProductInput(
          name: 'Tea',
          price: '4.50',
          cost: '2.00',
          stock: '10',
          categoryId: category.id,
        ),
      );
      await commands.create(const ProductInput(name: 'Cup', price: '3.00'));
      final plan = await bulk.previewPrices(
        category.id,
        const BulkPriceRule(BulkPriceMode.percentage, 1000),
      );
      expect(plan.lines.single.price.minorUnits, 495);
      expect(await bulk.applyPrices(plan), 1);
      final updated = (await catalog.watchItems().first).singleWhere(
        (p) => p.name == 'Tea',
      );
      expect(updated.price.minorUnits, 495);
      expect(updated.cost?.minorUnits, 200);
      expect(updated.stockSteps, 10);
      expect(
        (await catalog.priceHistory(updated.id)).map((p) => p.price.minorUnits),
        [495, 450],
      );
      expect(
        (await catalog.watchItems().first)
            .singleWhere((p) => p.name == 'Cup')
            .price
            .minorUnits,
        300,
      );
      await expectLater(
        bulk.applyPrices(plan),
        throwsA(isA<CatalogException>()),
      );
    });

    test('stale price preview cannot modify the catalog', () async {
      await commands.create(const ProductInput(name: 'Tea', price: '4.50'));
      final plan = await bulk.previewPrices(
        null,
        const BulkPriceRule(BulkPriceMode.fixed, 50),
      );
      await commands.create(const ProductInput(name: 'Cup', price: '3.00'));
      await expectLater(
        bulk.applyPrices(plan),
        throwsA(isA<CatalogException>()),
      );
      expect(
        (await catalog.watchItems().first)
            .singleWhere((p) => p.name == 'Tea')
            .price
            .minorUnits,
        450,
      );
    });

    test(
      'import validates all rows, detects file and archived duplicates',
      () async {
        await commands.create(
          const ProductInput(name: 'Café', price: '1', barcode: '00123'),
        );
        await commands.archiveProduct(
          (await catalog.watchItems().first).single,
        );
        final plan = await bulk.previewImport(
          csv(
            'name,price,barcode\nCAFÉ,1,\nTea,2,00123\nCup,3,X\nPlate,4,X\nBad,-1,\n',
          ),
        );
        expect(plan.lines.map((line) => line.problem), [
          ImportProblem.duplicateName,
          ImportProblem.duplicateBarcode,
          ImportProblem.duplicateBarcode,
          ImportProblem.duplicateBarcode,
          ImportProblem.invalid,
        ]);
        expect(plan.canApply, isFalse);
        await expectLater(bulk.applyImport(plan), throwsFormatException);
        expect(await catalog.watchItems().first, isEmpty);
      },
    );

    test('import is atomic and cannot be repeated', () async {
      final plan = await bulk.previewImport(
        csv(
          'name,price,barcode,cost,stock,unit\nTea,4.50,00123,2,12,each\nRice,3.20,,1.5,2.250,kilogram\n',
        ),
      );
      expect(plan.canApply, isTrue);
      expect(await bulk.applyImport(plan), 2);
      final items = await catalog.watchItems().first;
      expect(items.singleWhere((p) => p.name == 'Tea').barcode, '00123');
      expect(items.singleWhere((p) => p.name == 'Rice').stockSteps, 2250);
      await expectLater(
        bulk.applyImport(plan),
        throwsA(isA<CatalogException>()),
      );
      expect(await catalog.watchItems().first, hasLength(2));
    });

    test('rollback if a later line cannot be written', () async {
      final plan = await bulk.previewImport(csv('name,price\nTea,4\nCup,3\n'));
      await db.customStatement(
        "CREATE TRIGGER test_reject_cup BEFORE INSERT ON catalog_products WHEN NEW.name='Cup' BEGIN SELECT RAISE(ABORT,'test failure'); END",
      );
      await expectLater(bulk.applyImport(plan), throwsA(anything));
      expect(await catalog.watchItems().first, isEmpty);
      expect(
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM product_price_records')
                .getSingle())
            .read<int>('n'),
        0,
      );
    });
  });
}
