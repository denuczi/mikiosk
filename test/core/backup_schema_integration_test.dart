import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/backup_service.dart';
import 'package:mikiosk/core/data/storage_generations.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';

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
        await DriftStoreConfigurationRepository(db).create(profile);
        await service.create(file);
        await service.restore(file);
      } finally {
        await db.close();
      }
      final storage = StorageGenerations(root);
      final selected = storage.prepareStartup()!;
      final restored = open(selected);
      try {
        final loaded = (await DriftStoreConfigurationRepository(restored)
            .load())!;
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
        expect(await DriftStoreConfigurationRepository(fresh).load(), isNull);
      } finally {
        await fresh.close();
      }
    },
  );
}
