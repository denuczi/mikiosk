import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/backup_service.dart';
import 'package:mikiosk/core/data/report_performance_schema.dart';
import 'package:mikiosk/core/data/storage_generations.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/customer_credit_migration_fixture.dart';

void main() {
  test(
    'full Drift schema survives backup, restore and factory reset',
    () async {
      final sandbox = Directory.systemTemp.createTempSync(
        'mikiosk-schema-backup-',
      );
      addTearDown(() => sandbox.deleteSync(recursive: true));
      final root = Directory('${sandbox.path}/data')..createSync();
      AppDatabase open(Directory directory) =>
          AppDatabase(NativeDatabase(File('${directory.path}/mikiosk.sqlite')));
      final profile = StoreConfiguration(
        id: '59f819be-b15b-4717-b4b3-a09af110feba',
        businessName: 'Café São José',
        countryPackId: 'generic',
        countryPackVersion: 1,
        currencyCode: 'USD',
        locale: 'es',
        deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
        createdAtUtcMs: 1795262400000,
        updatedAtUtcMs: 1795262400000,
        rowVersion: 1,
      );
      final db = open(root);
      final service = BackupService(
        root: root,
        active: root,
        schemaVersion: db.schemaVersion,
      );
      final file = File('${sandbox.path}/store.mikiosk-backup');
      try {
        await DriftStoreConfigurationRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).create(profile);
        await service.create(file);
        await service.restore(file);
      } finally {
        await db.close();
      }
      final storage = StorageGenerations(root);
      final selected = storage.prepareStartup()!;
      final restored = open(selected);
      try {
        final loaded = (await DriftStoreConfigurationRepository(
          restored,
          access: const CommercialAccess.unprotected(),
        ).load())!;
        expect(loaded.businessName, profile.businessName);
        expect(loaded.deviceId, profile.deviceId);
        expect(loaded.createdAtUtcMs, profile.createdAtUtcMs);
        BackupService(
          root: root,
          active: selected,
          schemaVersion: restored.schemaVersion,
        ).reset();
      } finally {
        await restored.close();
      }
      final fresh = open(storage.prepareStartup()!);
      try {
        expect(
          await DriftStoreConfigurationRepository(
            fresh,
            access: const CommercialAccess.unprotected(),
          ).load(),
          isNull,
        );
      } finally {
        await fresh.close();
      }
    },
  );
  for (final legacyVersion in [23, 24, 25, 26]) {
    test(
      'restore a verified v$legacyVersion backup into v27 without changing source',
      () async {
        final sandbox = Directory.systemTemp.createTempSync(
          'mikiosk-v23-backup-',
        );
        addTearDown(() => sandbox.deleteSync(recursive: true));
        final source = Directory('${sandbox.path}/legacy')..createSync();
        final target = Directory('${sandbox.path}/current')..createSync();
        AppDatabase open(Directory directory) => AppDatabase(
          NativeDatabase(File('${directory.path}/mikiosk.sqlite')),
        );
        final legacy = open(source);
        await DriftStoreConfigurationRepository(
          legacy,
          access: const CommercialAccess.unprotected(),
        ).create(
          StoreConfiguration(
            id: '59f819be-b15b-4717-b4b3-a09af110feba',
            businessName: 'Legacy shop',
            countryPackId: 'generic',
            countryPackVersion: 1,
            currencyCode: 'USD',
            locale: 'en',
            deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
            createdAtUtcMs: 1000,
            updatedAtUtcMs: 1000,
            rowVersion: 1,
          ),
        );
        await legacy.close();
        final raw = sqlite3.open('${source.path}/mikiosk.sqlite');
        try {
          for (final name in reportPerformanceIndexes.keys) {
            raw.execute('DROP INDEX $name');
          }
          if (legacyVersion == 23) {
            removeV24Purchases(raw);
          } else if (legacyVersion == 24) {
            raw.execute('DROP TABLE commercial_audit_events');
          } else {
            if (legacyVersion == 25) {
              raw.execute('DROP TRIGGER commercial_audit_no_replace');
            }
            raw.execute(
              "INSERT INTO commercial_audit_events VALUES ('sale_completed','sale-1','owner-1','Owner','owner',NULL,NULL,1000)",
            );
          }
          raw.execute('PRAGMA user_version=$legacyVersion');
        } finally {
          raw.close();
        }
        final backup = File('${sandbox.path}/legacy.mikiosk-backup');
        await BackupService(
          root: source,
          active: source,
          schemaVersion: legacyVersion,
        ).create(backup);
        final current = open(target);
        await current.customSelect('SELECT 1').get();
        try {
          await BackupService(
            root: target,
            active: target,
            schemaVersion: 27,
          ).restore(backup);
        } finally {
          await current.close();
        }
        final selected = StorageGenerations(target).prepareStartup()!;
        final restored = open(selected);
        try {
          final store = await DriftStoreConfigurationRepository(
            restored,
            access: const CommercialAccess.unprotected(),
          ).load();
          expect(store?.businessName, 'Legacy shop');
          expect(
            await restored
                .customSelect('SELECT * FROM commercial_audit_events')
                .get(),
            hasLength(legacyVersion >= 25 ? 1 : 0),
          );
          expect(
            await restored
                .customSelect('SELECT * FROM procurement_receipts')
                .get(),
            isEmpty,
          );
          expect(
            await restored
                .customSelect(
                  "SELECT name FROM sqlite_schema WHERE type='trigger' AND name='commercial_audit_no_replace'",
                )
                .get(),
            hasLength(1),
          );
          final indexes = await restored
              .customSelect("SELECT name FROM sqlite_schema WHERE type='index'")
              .get();
          expect(
            indexes.map((row) => row.read<String>('name')),
            containsAll(reportPerformanceIndexes.keys),
          );
          expect(
            (await restored.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version'),
            restored.schemaVersion,
          );
        } finally {
          await restored.close();
        }
        final original = sqlite3.open('${source.path}/mikiosk.sqlite');
        try {
          expect(
            original.select('PRAGMA user_version').single.values.single,
            legacyVersion,
          );
        } finally {
          original.close();
        }
      },
    );
  }
}
