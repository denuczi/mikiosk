import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/backup_service.dart';
import 'package:mikiosk/core/data/storage_generations.dart';
import 'package:mikiosk/core/domain/app_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory sandbox;
  late Directory root;
  late BackupService service;
  late Database db;
  bool closed = false;

  setUp(() {
    sandbox = Directory.systemTemp.createTempSync('mikiosk-backup-test-');
    root = Directory('${sandbox.path}/active')..createSync();
    db = sqlite3.open('${root.path}/mikiosk.sqlite');
    closed = false;
    db.execute('PRAGMA journal_mode=WAL');
    db.execute('PRAGMA wal_autocheckpoint=0');
    db.execute('PRAGMA user_version=23');
    db.execute(
      'CREATE TABLE catalog_products (id INTEGER PRIMARY KEY, image_path TEXT, name TEXT)',
    );
    db.execute('CREATE TABLE checkout_attempt_records (state TEXT)');
    db.execute('CREATE TABLE sale_return_attempts (state TEXT)');
    db.execute('CREATE TABLE sales (id INTEGER PRIMARY KEY, total INTEGER)');
    db.execute(
      "INSERT INTO catalog_products VALUES (1, 'product-images/item.png', 'Café')",
    );
    db.execute('INSERT INTO sales VALUES (1, 12345)');
    Directory('${root.path}/product-images').createSync();
    File('${root.path}/product-images/item.png').writeAsBytesSync([1, 2, 3]);
    File('${root.path}/mikiosk-preferences-v1.json').writeAsStringSync(
      jsonEncode(
        const AppPreferences(language: AppLanguagePreference.es).toJson(),
      ),
    );
    service = BackupService(root: root, active: root, schemaVersion: 23);
  });
  tearDown(() {
    if (!closed) db.close();
    sandbox.deleteSync(recursive: true);
  });

  test('oversized image is rejected without publishing a backup', () async {
    final image = File('${root.path}/product-images/item.png');
    final handle = image.openSync(mode: FileMode.write);
    try {
      handle.truncateSync(5 * 1024 * 1024 + 1);
    } finally {
      handle.closeSync();
    }
    final destination = File('${sandbox.path}/oversized.mikiosk-backup');
    await expectLater(
      service.create(destination),
      throwsA(
        isA<BackupException>().having(
          (error) => error.issue,
          'issue',
          BackupIssue.limit,
        ),
      ),
    );
    expect(destination.existsSync(), isFalse);
    expect(db.select('SELECT total FROM sales').single['total'], 12345);
  });

  test(
    'backup includes WAL, images and preferences, restore preserves recovery',
    () async {
      final backup = File('${sandbox.path}/store.mikiosk-backup');
      await service.create(backup);
      db.execute('UPDATE sales SET total=999 WHERE id=1');
      final recovery = await service.restore(backup);
      expect(File(recovery).existsSync(), isTrue);
      expect(db.select('SELECT total FROM sales').single['total'], 999);
      db.close();
      closed = true;
      final directory = StorageGenerations(root).prepareStartup()!;
      final restored = sqlite3.open('${directory.path}/mikiosk.sqlite');
      try {
        expect(
          restored.select('SELECT total FROM sales').single['total'],
          12345,
        );
        expect(
          restored.select('SELECT name FROM catalog_products').single['name'],
          'Café',
        );
        expect(
          File('${directory.path}/product-images/item.png').readAsBytesSync(),
          [1, 2, 3],
        );
        expect(
          File('${directory.path}/mikiosk-preferences-v1.json')
              .readAsStringSync(),
          contains('"language":"es"'),
        );
        expect(File('${root.path}/mikiosk.sqlite').existsSync(), isFalse);
      } finally {
        restored.close();
      }
    },
  );

  test('tampered and truncated backups never activate a generation', () async {
    final backup = File('${sandbox.path}/store.mikiosk-backup');
    await service.create(backup);
    final bytes = backup.readAsBytesSync();
    final broken = File('${sandbox.path}/broken.mikiosk-backup');
    broken.writeAsBytesSync(bytes.sublist(0, bytes.length - 1));
    await expectLater(service.restore(broken), throwsA(isA<BackupException>()));
    bytes[bytes.length - 1] ^= 1;
    broken.writeAsBytesSync(bytes);
    await expectLater(service.restore(broken), throwsA(isA<BackupException>()));
    expect(StorageGenerations(root).selected(), isNull);
    expect(db.select('SELECT total FROM sales').single['total'], 12345);
  });

  test(
    'missing images and existing destinations fail without publishing',
    () async {
      final backup = File('${sandbox.path}/store.mikiosk-backup');
      File('${root.path}/product-images/item.png').deleteSync();
      await expectLater(
        service.create(backup),
        throwsA(isA<BackupException>()),
      );
      expect(backup.existsSync(), isFalse);
      backup.writeAsStringSync('existing');
      await expectLater(
        service.create(backup),
        throwsA(isA<BackupException>()),
      );
      expect(backup.readAsStringSync(), 'existing');
    },
  );

  test(
    'pending payment blocks reset and restore, reset leaves a new empty store',
    () async {
      final backup = File('${sandbox.path}/store.mikiosk-backup');
      await service.create(backup);
      db.execute("INSERT INTO checkout_attempt_records VALUES ('open')");
      expect(service.reset, throwsA(isA<BackupException>()));
      await expectLater(
        service.restore(backup),
        throwsA(isA<BackupException>()),
      );
      db.execute('DELETE FROM checkout_attempt_records');
      final storage = StorageGenerations(root);
      storage.recovery.createSync();
      File('${storage.recovery.path}/old').writeAsStringSync('old');
      service.reset();
      db.close();
      closed = true;
      final fresh = storage.prepareStartup()!;
      final empty = sqlite3.open('${fresh.path}/mikiosk.sqlite');
      try {
        expect(empty.select('PRAGMA user_version').single.values.single, 0);
        expect(
          empty.select("SELECT name FROM sqlite_schema WHERE type='table'"),
          isEmpty,
        );
      } finally {
        empty.close();
      }
      expect(
        File('${root.path}/mikiosk-preferences-v1.json').existsSync(),
        isFalse,
      );
      expect(Directory('${root.path}/product-images').existsSync(), isFalse);
      expect(storage.recovery.existsSync(), isFalse);
      expect(backup.existsSync(), isTrue);
      expect(storage.prepareStartup()!.path, fresh.path);
    },
  );
}
