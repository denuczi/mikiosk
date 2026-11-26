import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/barcode_labels.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

void main() {
  const deviceId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const a = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  const b = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
  const c = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';
  const now = 1795305600000;

  BarcodeLabelLayout sheet({int first = 1}) => BarcodeLabelLayout(
    paper: LabelPaper.a4,
    width: 70,
    height: 40,
    margin: 8,
    gap: 3,
    firstSlot: first,
  );

  test('physical layout preserves skipped slots and exact page boundaries', () {
    final layout = sheet(first: 12);
    expect(layout.columns, 2);
    expect(layout.rows, 6);
    expect(layout.capacity, 12);
    expect(layout.position(0), (page: 0, x: 81.0, y: 223.0));
    expect(layout.position(1), (page: 1, x: 8.0, y: 8.0));
    expect(layout.pages(1), 1);
    expect(layout.pages(2), 2);
    expect(layout.pages(13), 2);
    expect(layout.pages(14), 3);
  });

  test('roll and sheet dimensions reject invalid and excessive jobs', () {
    final roll = BarcodeLabelLayout(
      paper: LabelPaper.roll,
      width: 60,
      height: 40,
      margin: 0,
      gap: 0,
    );
    expect(roll.capacity, 1);
    expect(roll.pages(200), 200);
    expect(() => roll.pages(201), throwsFormatException);
    expect(() => sheet().pages(1001), throwsFormatException);
    expect(() => sheet(first: 13), throwsFormatException);
    expect(() => sheet().pages(0), throwsFormatException);
    expect(
      () => BarcodeLabelLayout(
        paper: LabelPaper.a6,
        width: 150,
        height: 40,
        margin: 5,
        gap: 2,
      ),
      throwsFormatException,
    );
    expect(
      () => BarcodeLabelLayout(
        paper: LabelPaper.a4,
        width: double.nan,
        height: 40,
        margin: 5,
        gap: 2,
      ),
      throwsFormatException,
    );
  });

  test(
    'actual encoding enforces minimum module width for common symbologies',
    () {
      for (final code in [
        'MK12345678',
        '4006381333931',
        '036000291452',
        '96385074',
      ]) {
        final geometry = LabelBarcodeGeometry(code, 70, 35);
        expect(geometry.moduleWidth, greaterThanOrEqualTo(.375));
        expect(geometry.moduleWidth, lessThanOrEqualTo(.4 + 1e-9));
        expect(
          geometry.barWidth + 22 * geometry.moduleWidth,
          lessThanOrEqualTo(66 + 1e-9),
        );
      }
      expect(
        () => LabelBarcodeGeometry('MK12345678', 25, 35),
        throwsFormatException,
      );
      expect(
        () => LabelBarcodeGeometry(List.filled(64, 'W').join(), 70, 35),
        throwsFormatException,
      );
      expect(
        () => LabelBarcodeGeometry('4006381333931', 70, 5),
        throwsFormatException,
      );
      expect(() => labelBarcode('4006381333932'), throwsA(isA<Exception>()));
      expect(isInternalBarcode(newInternalBarcode()), isTrue);
    },
  );

  group('persistent label codes', () {
    late AppDatabase db;
    late DriftCatalogRepository repo;
    CatalogItem product(String id, {String? barcode, bool active = true}) =>
        CatalogItem(
          id: id,
          name: 'Item $id',
          price: Money(1234, Currency('USD', 2)),
          categoryId: null,
          barcode: barcode,
          isActive: active,
          rowVersion: 1,
          stockSteps: 15,
        );
    Future<void> insert(CatalogItem item) =>
        repo.insertItem(item, deviceId: deviceId, timestampUtcMs: now);
    Future<List<CatalogItem>> assign(List<String> ids) =>
        repo.generateMissingLabelCodes(
          ids,
          deviceId: deviceId,
          timestampUtcMs: now + 1,
        );
    Future<int> ledgerCount() async =>
        (await db
                .customSelect(
                  'SELECT COUNT(*) AS total FROM inventory_movements',
                )
                .getSingle())
            .read<int>('total');

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftCatalogRepository(
        db,
        const UuidV7Generator(),
        access: const CommercialAccess.unprotected(),
      );
    });
    tearDown(() => db.close());

    test(
      'generation preserves existing codes, stock and financial history',
      () async {
        await insert(product(a));
        await insert(product(b, barcode: '4006381333931'));
        final movements = await ledgerCount();
        final beforePrices = await repo.priceHistory(a);
        final generated = await assign([a, b]);
        final code = generated.first.barcode!;
        expect(isInternalBarcode(code), isTrue);
        expect(generated.first.rowVersion, 2);
        expect(generated.last.barcode, '4006381333931');
        expect(generated.last.rowVersion, 1);
        expect((await repo.findSellableByBarcode(code))?.id, a);
        expect((await repo.findSellableByBarcode(code))?.stockSteps, 15);
        expect(await ledgerCount(), movements);
        expect((await repo.priceHistory(a)).length, beforePrices.length);
        final again = await assign([a, b]);
        expect(again.first.barcode, code);
        expect(again.first.rowVersion, 2);
        expect(await ledgerCount(), movements);
      },
    );

    test(
      'invalid or repeated selection cannot partially assign codes',
      () async {
        await insert(product(a));
        await insert(product(b, active: false));
        await expectLater(assign([a, b]), throwsA(isA<CatalogException>()));
        expect((await repo.findSellableById(a))?.barcode, isNull);
        await expectLater(assign([a, a]), throwsArgumentError);
        expect((await repo.findSellableById(a))?.barcode, isNull);
      },
    );

    test(
      'a retired internal code cannot be assigned to another product',
      () async {
        await insert(product(a));
        final generated = (await assign([a])).single;
        await repo.archiveItem(
          generated,
          deviceId: deviceId,
          timestampUtcMs: now + 2,
        );
        await expectLater(
          insert(product(c, barcode: generated.barcode)),
          throwsA(
            isA<CatalogException>().having(
              (error) => error.code,
              'code',
              CatalogErrorCode.duplicateBarcode,
            ),
          ),
        );
        expect(await repo.findSellableById(c), isNull);
        expect(await repo.findSellableByBarcode(generated.barcode!), isNull);
        final archived = (await repo.watchArchivedItems().first).single;
        await repo.restoreItem(
          archived,
          deviceId: deviceId,
          timestampUtcMs: now + 3,
        );
        expect((await repo.findSellableByBarcode(generated.barcode!))?.id, a);
      },
    );
  });
}
