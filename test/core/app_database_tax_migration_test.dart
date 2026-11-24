import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';

void main() {
  test(
    'schema v3 upgrades to v10 with no loss of the existing store',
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
            sqlite.execute(
              'CREATE TABLE catalog_products (id TEXT PRIMARY KEY, deleted_at INTEGER)',
            );
            sqlite.execute(
              'CREATE TABLE catalog_barcodes (id TEXT PRIMARY KEY, product_id TEXT NOT NULL, deleted_at INTEGER)',
            );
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
      expect(version.read<int>('user_version'), 10);
      final taxTable = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='tax_rule_records'",
          )
          .get();
      expect(taxTable.length, 1);
    },
  );
}
