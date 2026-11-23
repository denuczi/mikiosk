import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/legacy_storage_migration.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory root;
  late Directory current;
  late Directory legacy;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('mikiosk_storage_');
    current = Directory('${root.path}/io.github.denuczi.mikiosk');
    legacy = await Directory('${root.path}/org.kioskpos.kiosk_pos').create();
  });
  tearDown(() async => root.delete(recursive: true));

  Future<void> migrate() =>
      migrateLegacyStorage(current, legacyDirectories: [current, legacy]);

  test(
    'new installation creates storage without inventing legacy data',
    () async {
      await migrate();
      expect(await current.exists(), isTrue);
      expect(await current.list().toList(), isEmpty);
    },
  );

  test('migration includes committed WAL data and retains originals', () async {
    final source = sqlite3.open('${legacy.path}/kiosk_pos.sqlite');
    addTearDown(source.close);
    source.execute('PRAGMA journal_mode = WAL');
    source.execute('PRAGMA wal_autocheckpoint = 0');
    source.execute('CREATE TABLE retained (name TEXT)');
    source.execute("INSERT INTO retained VALUES ('Existing shop')");
    source.execute('PRAGMA user_version = 4');
    final preferences = File('${legacy.path}/mikiosk-preferences-v1.json');
    await preferences.writeAsString('{"locale":"es"}');

    await migrate();
    final migrated = sqlite3.open('${current.path}/mikiosk.sqlite');
    try {
      expect(
        migrated.select('SELECT name FROM retained').single['name'],
        'Existing shop',
      );
      expect(migrated.select('PRAGMA user_version').single.values.single, 4);
    } finally {
      migrated.close();
    }
    expect(
      source.select('SELECT name FROM retained').single['name'],
      'Existing shop',
    );
    expect(await preferences.exists(), isTrue);
    expect(
      await File('${current.path}/mikiosk-preferences-v1.json').readAsString(),
      '{"locale":"es"}',
    );
    expect(
      await current.list().where((entry) => entry is Directory).isEmpty,
      isTrue,
    );

    // A subsequent launch must not replace a store with its older snapshot.
    source.execute("INSERT INTO retained VALUES ('Legacy-only change')");
    await migrate();
    final reopened = sqlite3.open('${current.path}/mikiosk.sqlite');
    try {
      expect(reopened.select('SELECT * FROM retained'), hasLength(1));
    } finally {
      reopened.close();
    }
  });

  test('same-directory rename preserves existing preferences', () async {
    await current.create();
    final source = sqlite3.open('${current.path}/kiosk_pos.sqlite');
    source.execute('CREATE TABLE retained (id INTEGER)');
    source.close();
    final preferences = File('${current.path}/mikiosk-preferences-v1.json');
    await preferences.writeAsString('current preferences');
    await migrate();
    expect(await File('${current.path}/mikiosk.sqlite').exists(), isTrue);
    expect(await preferences.readAsString(), 'current preferences');
    expect(await File('${current.path}/kiosk_pos.sqlite').exists(), isTrue);
  });

  test('corrupt legacy data fails without publishing an empty store', () async {
    await File('${legacy.path}/kiosk_pos.sqlite')
        .writeAsString('invalid SQLite');
    await expectLater(migrate(), throwsA(isA<SqliteException>()));
    expect(await File('${current.path}/mikiosk.sqlite').exists(), isFalse);
    expect(await current.list().toList(), isEmpty);
  });

  test('multiple legacy stores require an explicit choice', () async {
    await current.create();
    for (final directory in [current, legacy]) {
      final database = sqlite3.open('${directory.path}/kiosk_pos.sqlite');
      database.execute('CREATE TABLE retained (id INTEGER)');
      database.close();
    }
    await expectLater(migrate(), throwsStateError);
    expect(await File('${current.path}/mikiosk.sqlite').exists(), isFalse);
  });
}
