import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

const _insert =
    "INSERT INTO commercial_audit_events VALUES ('sale_completed','sale-1','owner-1','Owner','owner',NULL,NULL,1000)";
const _replace =
    "INSERT OR REPLACE INTO commercial_audit_events VALUES ('sale_completed','sale-1','other','Other','cashier',NULL,NULL,2000)";

Future<void> _assertImmutable(AppDatabase database) async {
  await database.customStatement('PRAGMA recursive_triggers=OFF');
  for (final sql in [
    _replace,
    "UPDATE commercial_audit_events SET operator_name='Other'",
    'DELETE FROM commercial_audit_events',
  ]) {
    await expectLater(
      database.customStatement(sql),
      throwsA(isA<SqliteException>()),
    );
  }
  final rows = await database
      .customSelect('SELECT * FROM commercial_audit_events')
      .get();
  expect(rows.single.read<String>('operator_name'), 'Owner');
  expect(rows.single.read<int>('occurred_at'), 1000);
}

void main() {
  test(
    'fresh schema rejects replacement with recursive triggers disabled',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await database.customStatement(_insert);
      await _assertImmutable(database);
    },
  );

  test(
    'v25 migration retains audit history and installs replacement guard',
    () async {
      final root = Directory.systemTemp.createTempSync('mikiosk-audit-v25-');
      addTearDown(() => root.deleteSync(recursive: true));
      final file = File('${root.path}/mikiosk.sqlite');
      final initial = AppDatabase(NativeDatabase(file));
      try {
        await initial.customStatement(_insert);
      } finally {
        await initial.close();
      }
      final legacy = sqlite3.open(file.path);
      try {
        legacy.execute('DROP TRIGGER commercial_audit_no_replace');
        legacy.execute('PRAGMA user_version=25');
      } finally {
        legacy.close();
      }
      final migrated = AppDatabase(NativeDatabase(file));
      try {
        expect(
          (await migrated.customSelect('PRAGMA user_version').getSingle())
              .read<int>('user_version'),
          26,
        );
        await _assertImmutable(migrated);
      } finally {
        await migrated.close();
      }
    },
  );
}
