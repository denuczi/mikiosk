import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';

/// Previous installations need only additive schema changes to v10.
void main() {
  for (final version in [1, 2]) {
    test('upgrading schema v$version retains existing store and adds promotions', () async {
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
            // Schema v2 adds catalog structures; these tables do not need to be
            // accessed to verify the additive v2→v5 promotion-table migration.
            if (version >= 2) {
              sqlite.execute(
                'CREATE TABLE catalog_products (id TEXT PRIMARY KEY, deleted_at INTEGER)',
              );
              sqlite.execute(
                'CREATE TABLE catalog_barcodes (id TEXT PRIMARY KEY, product_id TEXT NOT NULL, deleted_at INTEGER)',
              );
            }
            sqlite.execute('PRAGMA user_version = $version');
          },
        ),
      );
      addTearDown(db.close);
      expect(db.schemaVersion, 10);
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
      expect(userVersion.read<int>('user_version'), 10);
    });
  }
}
