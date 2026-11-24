import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';

import '../support/legacy_catalog_migration_fixture.dart';

/// Previous installations need only additive schema changes to v16.
void main() {
  for (final version in [1, 2]) {
    test(
      'upgrading schema v$version retains existing store and adds promotions',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (sqlite) {
              sqlite.execute('''
CREATE TABLE store_profiles (
  id TEXT NOT NULL PRIMARY KEY,
  slot TEXT NOT NULL UNIQUE,
  business_name TEXT NOT NULL,
  country_pack_id TEXT NOT NULL,
  country_pack_version INTEGER NOT NULL,
  currency_code TEXT NOT NULL,
  locale TEXT NOT NULL,
  device_id TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  row_version INTEGER NOT NULL
)''');
              sqlite.execute(
                '''
INSERT INTO store_profiles (id, slot, business_name, country_pack_id,
 country_pack_version, currency_code, locale, device_id, created_at,
 updated_at, deleted_at, row_version)
VALUES ('a', 'primary', 'Existing shop', 'generic', 1, 'USD', 'en', 'dev', 1, 1, NULL, 1)''',
              );
              // Schema v2 already contains the full catalog.
              if (version >= 2) {
                createV2Catalog(sqlite);
              }
              sqlite.execute('PRAGMA user_version = $version');
            },
          ),
        );
        addTearDown(db.close);
        expect(db.schemaVersion, 16);
        final store = await db
            .customSelect('SELECT business_name FROM store_profiles')
            .getSingle();
        expect(store.read<String>('business_name'), 'Existing shop');
        final tables = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'discount_rules'",
            )
            .get();
        expect(tables.length, 1);
        final userVersion = await db
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(userVersion.read<int>('user_version'), 16);
        if (version >= 2) {
          final legacyPrices = await db
              .customSelect(
                'SELECT product_id, price_minor, currency_code, currency_fraction_digits, '
                'unit_code, is_baseline, device_id FROM product_price_records ORDER BY product_id',
              )
              .get();
          expect(legacyPrices, hasLength(2));
          expect(legacyPrices.map((row) => row.read<String>('product_id')), [
            'product-1',
            'product-2',
          ]);
          expect(legacyPrices.map((row) => row.read<int>('price_minor')), [
            1250,
            850,
          ]);
          for (final row in legacyPrices) {
            expect(row.read<String>('currency_code'), 'USD');
            expect(row.read<int>('currency_fraction_digits'), 2);
            expect(row.read<String>('unit_code'), 'each');
            expect(row.read<int>('is_baseline'), 1);
            expect(row.read<String>('device_id'), 'dev');
          }
          final preserved = await db
              .customSelect(
                'SELECT name, price_minor, row_version, deleted_at FROM catalog_products ORDER BY id',
              )
              .get();
          expect(preserved, hasLength(2));
          expect(preserved.first.read<String>('name'), 'Existing tea');
          expect(preserved.first.read<int>('price_minor'), 1250);
          expect(preserved.first.read<int>('row_version'), 3);
          expect(preserved.last.readNullable<int>('deleted_at'), 2);
          await db.customStatement(
            "UPDATE catalog_products SET price_minor = 1500, updated_at = 2000 WHERE id = 'product-1'",
          );
          final latest = await db
              .customSelect(
                "SELECT price_minor, is_baseline FROM product_price_records WHERE product_id = 'product-1' ORDER BY id DESC LIMIT 1",
              )
              .getSingle();
          expect(latest.read<int>('price_minor'), 1500);
          expect(latest.read<int>('is_baseline'), 0);
        }
      },
    );
  }
}
