import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';

void main() {
  late AppDatabase db;
  late DriftStoreConfigurationRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
  });

  tearDown(() async => db.close());

  StoreConfiguration newProfile(String id) => StoreConfiguration(
    id: id,
    businessName: 'My store',
    countryPackId: 'generic',
    countryPackVersion: 1,
    currencyCode: 'USD',
    locale: 'en',
    deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
    createdAtUtcMs: 1795262400000,
    updatedAtUtcMs: 1795262400000,
    rowVersion: 1,
  );

  test('current schema preserves store profile support', () async {
    expect(db.schemaVersion, 25);
    expect(await repository.load(), isNull);
    final columns = await db
        .customSelect('PRAGMA table_info(store_profiles)')
        .get();
    final names = columns.map((row) => row.read<String>('name')).toSet();
    expect(
      names,
      containsAll([
        'id',
        'device_id',
        'created_at',
        'updated_at',
        'deleted_at',
        'row_version',
      ]),
    );
  });

  test(
    'configuration round-trips to SQLite and preserves UTC integers',
    () async {
      final configuration = newProfile('59f819be-b15b-4717-b4b3-a09af110feba');
      await repository.create(configuration);
      final saved = (await repository.load())!;
      expect(saved.businessName, configuration.businessName);
      expect(saved.createdAtUtcMs, configuration.createdAtUtcMs);
      expect(saved.rowVersion, 1);
    },
  );

  test(
    'second initialization is rejected and first record remains intact',
    () async {
      await repository.create(
        newProfile('59f819be-b15b-4717-b4b3-a09af110feba'),
      );
      await expectLater(
        repository.create(newProfile('69f819be-b15b-4717-b4b3-a09af110feba')),
        throwsStateError,
      );
      expect(
        (await repository.load())!.id,
        '59f819be-b15b-4717-b4b3-a09af110feba',
      );
    },
  );
}
