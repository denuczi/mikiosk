import 'dart:convert';
import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/data/drift_store_profile_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/settings/domain/store_profile.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

final class _Clock implements Clock {
  const _Clock();
  @override
  DateTime nowUtc() => DateTime.fromMillisecondsSinceEpoch(2000, isUtc: true);
}

StoreConfiguration _store() => StoreConfiguration(
  id: '59f819be-b15b-4717-b4b3-a09af110feba',
  businessName: 'Original shop',
  countryPackId: 'generic',
  countryPackVersion: 1,
  currencyCode: 'USD',
  locale: 'en',
  deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
  createdAtUtcMs: 1000,
  updatedAtUtcMs: 1000,
  rowVersion: 1,
);

// Small static PNG fixture.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAFElEQVR4nGOUdEz5z8DAwMDEAAUAGb0Bwbgdq34AAAAASUVORK5CYII=',
);

StoreProfileInput _input({String name = 'Updated shop', bool logo = true}) =>
    StoreProfileInput({
      StoreProfileField.businessName: '  $name  ',
      StoreProfileField.legalName: 'Legal company',
      StoreProfileField.taxId: '001-ABC',
      StoreProfileField.phone: '+54 370 123 4567',
      StoreProfileField.email: 'contact@example.com',
      StoreProfileField.website: 'https://example.com',
      StoreProfileField.address: '12 Main Street',
      StoreProfileField.city: 'City',
      StoreProfileField.region: 'Region',
      StoreProfileField.postalCode: '0012',
      StoreProfileField.country: 'Country',
      StoreProfileField.receiptFooter: 'Thanks!\r\nVisit again.',
    }, logo: logo ? _png : null);

void main() {
  test('validates and normalizes optional commercial data', () {
    final input = _input();
    expect(input[StoreProfileField.businessName], 'Updated shop');
    expect(input[StoreProfileField.receiptFooter], 'Thanks!\nVisit again.');
    expect(input[StoreProfileField.postalCode], '0012');
    expect(input.logo, orderedEquals(_png));
    expect(input.values.clear, throwsUnsupportedError);
    expect(() => input.logo![0] = 0, throwsUnsupportedError);
    for (final pair in [
      (StoreProfileField.businessName, ' '),
      (StoreProfileField.businessName, 'x' * 121),
      (StoreProfileField.taxId, '12\u0000X'),
      (StoreProfileField.email, 'invalid@'),
      (StoreProfileField.website, 'javascript:alert(1)'),
      (StoreProfileField.website, 'https://user:secret@example.com'),
      (StoreProfileField.phone, '1\n2'),
    ]) {
      expect(
        () => StoreProfileInput({
          StoreProfileField.businessName: 'Shop',
          pair.$1: pair.$2,
        }),
        throwsArgumentError,
      );
    }
    expect(
      () => StoreProfileInput({
        StoreProfileField.businessName: 'Shop',
      }, logo: _png.sublist(0, 33)),
      throwsArgumentError,
    );
  });

  test('profile updates preserve store identity and support clearing optional fields', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final configs = DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    final repository = DriftStoreProfileRepository(
      db,
      const _Clock(),
      access: const CommercialAccess.unprotected(),
    );
    await configs.create(_store());
    final original = await repository.load();
    expect(original.details[StoreProfileField.businessName], 'Original shop');
    expect(original.details[StoreProfileField.email], isEmpty);
    final input = _input();
    final saved = await repository.save(original, input);
    expect(saved.rowVersion, 2);
    expect(saved.details.values, input.values);
    expect(saved.details.logo, orderedEquals(_png));
    final current = (await configs.load())!;
    expect(current.businessName, 'Updated shop');
    expect(current.id, _store().id);
    expect(current.currencyCode, 'USD');
    expect(current.countryPackId, 'generic');
    expect(current.countryPackVersion, 1);
    expect(current.locale, 'en');
    expect(current.deviceId, _store().deviceId);
    expect(current.createdAtUtcMs, 1000);
    expect(current.updatedAtUtcMs, 2000);
    final cleared = await repository.save(
      saved,
      StoreProfileInput({StoreProfileField.businessName: 'Updated shop'}),
    );
    expect(cleared.details[StoreProfileField.email], isEmpty);
    expect(cleared.details.logo, isNull);
    expect((await repository.load()).rowVersion, 3);
  });

  test(
    'stale edits and a failed details write do not overwrite committed data',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await DriftStoreConfigurationRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).create(_store());
      final repository = DriftStoreProfileRepository(
        db,
        const _Clock(),
        access: const CommercialAccess.unprotected(),
      );
      final original = await repository.load();
      final saved = await repository.save(original, _input());
      await expectLater(
        repository.save(original, _input(name: 'Stale')),
        throwsA(isA<StoreProfileConflict>()),
      );
      await db.customStatement('''
CREATE TRIGGER reject_profile BEFORE UPDATE ON store_profile_details
BEGIN SELECT RAISE(ABORT, 'test failure'); END
''');
      await expectLater(
        repository.save(saved, _input(name: 'Failed', logo: false)),
        throwsA(anything),
      );
      final after = await repository.load();
      expect(after.rowVersion, saved.rowVersion);
      expect(after.details.values, saved.details.values);
      expect(after.details.logo, orderedEquals(_png));
    },
  );

  test(
    'v15 migration preserves merchant identity and inventory detail schema',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'mikiosk_profile_v15_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/store.sqlite');
      final initial = AppDatabase(NativeDatabase(file));
      try {
        await DriftStoreConfigurationRepository(
          initial,
          access: const CommercialAccess.unprotected(),
        ).create(_store());
        await initial
            .into(initial.catalogProducts)
            .insert(
              CatalogProductsCompanion.insert(
                id: '69f819be-b15b-4717-b4b3-a09af110feba',
                name: 'Rice',
                priceMinor: 100,
                currencyCode: 'USD',
                currencyFractionDigits: 2,
                deviceId: _store().deviceId,
                createdAt: 1000,
                updatedAt: 1000,
                rowVersion: 1,
                stockSteps: const Value(10),
              ),
            );
        await initial.customStatement(
          'UPDATE catalog_products SET stock_steps = 12, row_version = 2, updated_at = 2000',
        );
        await initial.customStatement('''
INSERT INTO inventory_adjustment_details (movement_id, operation, reason)
SELECT id, 'receipt', 'Delivery' FROM inventory_movements WHERE kind = 'adjustment'
''');
      } finally {
        await initial.close();
      }
      final old = sqlite3.open(file.path);
      try {
        removeV17Currency(old);
        old.execute('DROP TABLE store_profile_details');
        old.execute('PRAGMA user_version = 15');
      } finally {
        old.close();
      }
      final db = AppDatabase(NativeDatabase(file));
      try {
        final repository = DriftStoreProfileRepository(
          db,
          const _Clock(),
          access: const CommercialAccess.unprotected(),
        );
        final profile = await repository.load();
        expect(profile.storeId, _store().id);
        expect(
          profile.details[StoreProfileField.businessName],
          'Original shop',
        );
        expect(profile.details[StoreProfileField.phone], isEmpty);
        expect(profile.rowVersion, 1);
        expect(
          (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
            'user_version',
          ),
          db.schemaVersion,
        );
        final detail = await db
            .customSelect('SELECT reason FROM inventory_adjustment_details')
            .getSingle();
        expect(detail.read<String>('reason'), 'Delivery');
        expect(
          (await db.select(db.catalogProducts).getSingle()).stockSteps,
          12,
        );
        await repository.save(profile, _input());
      } finally {
        await db.close();
      }
      final reopened = AppDatabase(NativeDatabase(file));
      try {
        final restored = await DriftStoreProfileRepository(
          reopened,
          const _Clock(),
          access: const CommercialAccess.unprotected(),
        ).load();
        expect(restored.details.values, _input().values);
        expect(restored.details.logo, orderedEquals(_png));
      } finally {
        await reopened.close();
      }
    },
  );
}
