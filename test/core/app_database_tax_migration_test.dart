import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';

import '../support/legacy_catalog_migration_fixture.dart';

void main() {
  test(
    'schema v3 upgrades to current schema with no loss of the existing store',
    () async {
      final database = AppDatabase(
        NativeDatabase.memory(
          setup: (sqlite) {
            sqlite.execute('''
CREATE TABLE store_profiles (
  id TEXT NOT NULL PRIMARY KEY, slot TEXT NOT NULL UNIQUE,
  business_name TEXT NOT NULL, country_pack_id TEXT NOT NULL,
  country_pack_version INTEGER NOT NULL, currency_code TEXT NOT NULL,
  locale TEXT NOT NULL, device_id TEXT NOT NULL, created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL, deleted_at INTEGER, row_version INTEGER NOT NULL
)''');
            sqlite.execute('''
INSERT INTO store_profiles VALUES
('id', 'primary', 'Existing shop', 'generic', 1, 'USD', 'en', 'dev', 1, 1, NULL, 1)
''');
            createV2Catalog(sqlite);
            createV3Promotions(sqlite);
            sqlite.execute('PRAGMA user_version = 3');
          },
        ),
      );
      addTearDown(database.close);
      final row = await database
          .customSelect('SELECT business_name FROM store_profiles')
          .getSingle();
      expect(row.read<String>('business_name'), 'Existing shop');
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.read<int>('user_version'), database.schemaVersion);
      final taxTable = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='tax_rule_records'",
          )
          .get();
      expect(taxTable.length, 1);
      final legacyPrices = await database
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
      final preserved = await database
          .customSelect(
            'SELECT name, price_minor, row_version, deleted_at FROM catalog_products ORDER BY id',
          )
          .get();
      expect(preserved, hasLength(2));
      expect(preserved.first.read<String>('name'), 'Existing tea');
      expect(preserved.first.read<int>('price_minor'), 1250);
      expect(preserved.first.read<int>('row_version'), 3);
      expect(preserved.last.readNullable<int>('deleted_at'), 2);
      await database.customStatement(
        "UPDATE catalog_products SET price_minor = 1500, updated_at = 2000 WHERE id = 'product-1'",
      );
      final latest = await database
          .customSelect(
            "SELECT price_minor, is_baseline FROM product_price_records WHERE product_id = 'product-1' ORDER BY id DESC LIMIT 1",
          )
          .getSingle();
      expect(latest.read<int>('price_minor'), 1500);
      expect(latest.read<int>('is_baseline'), 0);
    },
  );
}
