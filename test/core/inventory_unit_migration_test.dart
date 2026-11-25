import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/customer_credit_migration_fixture.dart';

void main() {
  const productId = '69f819be-b15b-4717-b4b3-a09af110feba';
  const device = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  Future<void> insertProduct(AppDatabase db, String id, QuantityUnit unit) => db
      .into(db.catalogProducts)
      .insert(
        CatalogProductsCompanion.insert(
          id: id,
          name: unit.code,
          priceMinor: 2000,
          currencyCode: 'USD',
          currencyFractionDigits: 2,
          unitCode: Value(unit.code),
          stockSteps: Value(unit.scale * 2),
          deviceId: device,
          createdAt: 1000,
          updatedAt: 1000,
          rowVersion: 1,
        ),
      )
      .then((_) {});

  test('fresh ledger accepts all supported units', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (var i = 0; i < QuantityUnit.values.length; i++) {
      final unit = QuantityUnit.values[i];
      await insertProduct(
        db,
        '${productId.substring(0, 34)}${i.toString().padLeft(2, '0')}',
        unit,
      );
    }
    final rows = await db
        .customSelect('SELECT unit_code FROM inventory_movements')
        .get();
    expect(
      rows.map((row) => row.read<String>('unit_code')).toSet(),
      QuantityUnit.values.map((unit) => unit.code).toSet(),
    );
  });

  test(
    'v22 ledger upgrade preserves IDs, adjustment metadata and guards',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'mikiosk-unit-migration-',
      );
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/store.sqlite');
      final initial = AppDatabase(NativeDatabase(file));
      try {
        await insertProduct(initial, productId, QuantityUnit.kilogram);
        await initial.customStatement(
          'UPDATE catalog_products SET stock_steps = 2500, row_version = 2',
        );
        await initial.customStatement(
          "INSERT INTO inventory_adjustment_details SELECT id, 'receipt', 'Delivery' FROM inventory_movements WHERE kind = 'adjustment'",
        );
      } finally {
        await initial.close();
      }
      // Reproduce the original v22 CHECK in a populated fixture, preserving the
      // real dependent tables, triggers and indexes of the application.
      final raw = sqlite3.open(file.path);
      try {
        raw.execute('PRAGMA foreign_keys = OFF');
        removeV23InventoryUnits(raw);
        final legacySql =
            raw
                    .select(
                      "SELECT sql FROM sqlite_schema WHERE name = 'inventory_movements'",
                    )
                    .single['sql']
                as String;
        expect(
          legacySql,
          contains("CHECK (unit_code IN ('each', 'kilogram', 'liter'))"),
        );
        expect(legacySql, isNot(contains("'pound'")));
        raw.execute('PRAGMA user_version = 22');
      } finally {
        raw.close();
      }
      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final details = await db
          .customSelect(
            'SELECT m.id, m.unit_code, m.resulting_steps, d.reason FROM inventory_movements m JOIN inventory_adjustment_details d ON d.movement_id = m.id',
          )
          .getSingle();
      expect(details.read<int>('id'), 2);
      expect(details.read<String>('unit_code'), 'kilogram');
      expect(details.read<int>('resulting_steps'), 2500);
      expect(details.read<String>('reason'), 'Delivery');
      expect(
        (await db.customSelect('PRAGMA foreign_keys').getSingle()).read<int>(
          'foreign_keys',
        ),
        1,
      );
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      expect(
        await db
            .customSelect(
              "SELECT name FROM sqlite_schema WHERE name = 'return_inventory_no_replace'",
            )
            .getSingleOrNull(),
        isNotNull,
      );
      await insertProduct(
        db,
        '79f819be-b15b-4717-b4b3-a09af110feba',
        QuantityUnit.pound,
      );
      final pound = await db
          .customSelect(
            "SELECT id, resulting_steps FROM inventory_movements WHERE unit_code = 'pound'",
          )
          .getSingle();
      expect(pound.read<int>('id'), greaterThan(2));
      expect(pound.read<int>('resulting_steps'), 2000);
      await expectLater(
        db.customStatement(
          'UPDATE inventory_movements SET resulting_steps = 0',
        ),
        throwsA(anything),
      );
    },
  );
}
