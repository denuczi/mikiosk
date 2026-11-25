import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';

import '../support/legacy_catalog_migration_fixture.dart';

void main() {
  test(
    'v4 to v19 adds unit, draft and image columns without rewriting products',
    () async {
      final database = AppDatabase(
        NativeDatabase.memory(
          setup: (sqlite) {
            sqlite.execute('''
CREATE TABLE store_profiles (
  id TEXT PRIMARY KEY NOT NULL, slot TEXT NOT NULL UNIQUE,
  business_name TEXT NOT NULL, country_pack_id TEXT NOT NULL,
  country_pack_version INTEGER NOT NULL, currency_code TEXT NOT NULL,
  locale TEXT NOT NULL, device_id TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
  deleted_at INTEGER, row_version INTEGER NOT NULL
)''');
            sqlite.execute('''
CREATE TABLE catalog_products (
  id TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL,
  category_id TEXT, price_minor INTEGER NOT NULL,
  currency_code TEXT NOT NULL, currency_fraction_digits INTEGER NOT NULL,
  is_active INTEGER NOT NULL, device_id TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
  deleted_at INTEGER, row_version INTEGER NOT NULL
)''');
            sqlite.execute('''
INSERT INTO catalog_products VALUES (
  'product-1', 'Existing tea', NULL, 250, 'USD', 2, 1, 'device',
  1000, 1000, NULL, 2
)''');
            sqlite.execute(
              'CREATE TABLE catalog_barcodes (id TEXT PRIMARY KEY, product_id TEXT NOT NULL, deleted_at INTEGER)',
            );
            createV3Promotions(sqlite);
            createV4Taxes(sqlite);
            sqlite.execute('PRAGMA user_version = 4');
          },
        ),
      );
      addTearDown(database.close);
      final existing = await database
          .customSelect(
            "SELECT name, price_minor, row_version, unit_code, image_path, stock_steps, reserved_steps "
            "FROM catalog_products "
            "WHERE id = 'product-1'",
          )
          .getSingle();
      expect(existing.read<String>('name'), 'Existing tea');
      expect(existing.read<int>('price_minor'), 250);
      expect(existing.read<int>('row_version'), 2);
      expect(existing.read<String>('unit_code'), 'each');
      expect(existing.readNullable<String>('image_path'), isNull);
      expect(existing.read<int>('stock_steps'), 0);
      expect(existing.read<int>('reserved_steps'), 0);
      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' "
            "AND name='saved_draft_records'",
          )
          .get();
      expect(tables, hasLength(1));
      expect(
        (await database.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        database.schemaVersion,
      );
    },
  );
}
