import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/core/domain/id_generator.dart';

final class _TestIds implements IdGenerator {
  @override
  String next() => 'e69baa9a-4b6b-4a37-89ed-a7c64534f7d0';
}

void main() {
  late AppDatabase database;
  late DriftCatalogRepository repository;
  final currency = Currency('USD', 2);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftCatalogRepository(
      database,
      _TestIds(),
      access: const CommercialAccess.unprotected(),
    );
  });
  tearDown(() async => database.close());

  test('product selling unit survives pagination, barcode and edits', () async {
    final product = CatalogItem(
      id: 'b93e29da-fc32-4e6d-977e-a789dd98ef1c',
      name: 'Bulk rice',
      categoryId: null,
      barcode: 'BULK001',
      isActive: true,
      rowVersion: 1,
      price: Money(900, currency),
      unit: QuantityUnit.kilogram,
    );
    await repository.insertItem(
      product,
      deviceId: '1f2687fd-e5fd-4efb-a870-9610d35d3c62',
      timestampUtcMs: 1000,
    );
    final first = await repository
        .watchPage(const CatalogPageQuery(scope: CatalogPageScope.sellable))
        .first;
    expect(first.items.single.unit, QuantityUnit.kilogram);
    expect(
      (await repository.findSellableByBarcode('BULK001'))!.unit,
      QuantityUnit.kilogram,
    );
    final updated = CatalogItem(
      id: product.id,
      name: product.name,
      categoryId: null,
      barcode: product.barcode,
      isActive: true,
      rowVersion: 1,
      price: Money(1200, currency),
      unit: QuantityUnit.liter,
    );
    await repository.updateItem(
      updated,
      deviceId: '1f2687fd-e5fd-4efb-a870-9610d35d3c62',
      timestampUtcMs: 2000,
    );
    expect(
      (await repository.findSellableById(
        'b93e29da-fc32-4e6d-977e-a789dd98ef1c',
      ))!.unit,
      QuantityUnit.liter,
    );
  });
}
