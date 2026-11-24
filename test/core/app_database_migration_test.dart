import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:sqlite3/sqlite3.dart';

/// Opens a real v1 database on disk. An in-memory v2 database cannot prove
/// that existing merchant data survives the production migration path.
void main() {
  test(
    'migrating v1 to v7 retains the store and creates catalog tables',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'mikiosk_v1_',
      );
      addTearDown(() async {
        if (await temporaryDirectory.exists()) {
          await temporaryDirectory.delete(recursive: true);
        }
      });
      final databaseFile = File('${temporaryDirectory.path}/store.sqlite');
      final legacy = sqlite3.open(databaseFile.path);
      try {
        legacy.execute('''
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
        )
      ''');
        legacy.execute('''
        INSERT INTO store_profiles (
          id, slot, business_name, country_pack_id,
          country_pack_version, currency_code, locale, device_id,
          created_at, updated_at, deleted_at, row_version
        ) VALUES (
          '59f819be-b15b-4717-b4b3-a09af110feba', 'primary', 'Existing shop',
          'generic', 1, 'USD', 'en',
          'e6835951-c39a-4159-b593-c2e17ac6f8df',
          1795262400000, 1795262400000, NULL, 1
        )
      ''');
        legacy.execute('PRAGMA user_version = 1');
      } finally {
        legacy.close();
      }

      final database = AppDatabase(NativeDatabase(databaseFile));
      try {
        final store = await DriftStoreConfigurationRepository(database).load();
        expect(store, isNotNull);
        expect(store!.businessName, 'Existing shop');
        expect(store.rowVersion, 1);
        final tables = await database
            .customSelect("SELECT name FROM sqlite_master WHERE type='table'")
            .get();
        expect(
          tables.map((table) => table.read<String>('name')),
          containsAll([
            'store_profiles',
            'catalog_categories',
            'catalog_products',
            'catalog_barcodes',
          ]),
        );
        final indexRows = await database
            .customSelect("SELECT name FROM sqlite_master WHERE type='index'")
            .get();
        expect(
          indexRows.map((index) => index.read<String>('name')),
          contains('idx_active_catalog_barcodes'),
        );
        final version = await database
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), 7);
      } finally {
        await database.close();
      }
    },
  );

  test(
    'migrating v5 to v7 adds image_path without rewriting products',
    () async {
      final database = AppDatabase(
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
            sqlite.execute('''
CREATE TABLE catalog_products (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  category_id TEXT,
  price_minor INTEGER NOT NULL,
  currency_code TEXT NOT NULL,
  currency_fraction_digits INTEGER NOT NULL,
  unit_code TEXT NOT NULL DEFAULT 'each',
  is_active INTEGER NOT NULL,
  device_id TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  row_version INTEGER NOT NULL
)''');
            sqlite.execute('''
INSERT INTO catalog_products VALUES (
  'product-1', 'Existing coffee', NULL, 1250, 'USD', 2, 'each', 1, 'device',
  1000, 1000, NULL, 3
)''');
            sqlite.execute('PRAGMA user_version = 5');
          },
        ),
      );
      addTearDown(database.close);
      final existing = await database
          .customSelect(
            'SELECT name, price_minor, unit_code, image_path, row_version '
            "FROM catalog_products WHERE id = 'product-1'",
          )
          .getSingle();
      expect(existing.read<String>('name'), 'Existing coffee');
      expect(existing.read<int>('price_minor'), 1250);
      expect(existing.read<String>('unit_code'), 'each');
      expect(existing.readNullable<String>('image_path'), isNull);
      expect(existing.read<int>('row_version'), 3);
      expect(database.schemaVersion, 7);
    },
  );
}
