import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/features/access/data/access_credentials.dart';
import 'package:mikiosk/features/access/data/access_installation.dart';
import 'package:mikiosk/features/access/data/local_access_service.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/presentation/access_controller.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  const clock = SystemClock();
  const password = 'Tienda42';
  late Directory root;
  LocalAccessService? service;

  setUp(() {
    root = Directory.systemTemp.createTempSync('mikiosk-access-installation-');
  });

  tearDown(() {
    service?.close();
    service = null;
    root.deleteSync(recursive: true);
  });

  LocalAccessService open() => service = openAccessInstallation(root, clock);

  void close() {
    service!.close();
    service = null;
  }

  test('new installation is optional and the marker survives reopening', () {
    final initial = open();
    final id = initial.installationId;
    expect(initial.configured, isFalse);
    expect(initial.enabled, isFalse);
    expect(initial.idleMinutes, 5);
    close();
    expect(open().installationId, id);
    expect(service!.enabled, isFalse);
  });

  test('missing database cannot become an unprotected installation', () {
    open();
    close();
    final file = File(p.join(root.path, LocalAccessService.fileName));
    file.deleteSync();
    expect(open, throwsA(isA<AccessException>()));
    expect(file.existsSync(), isFalse);
  });

  test('a replacement security database cannot match the old marker', () {
    final original = open().installationId;
    close();
    File(p.join(root.path, LocalAccessService.fileName)).deleteSync();
    final replacement = LocalAccessService.create(root, clock);
    expect(replacement.installationId, isNot(original));
    replacement.close();
    expect(open, throwsA(isA<AccessException>()));
  });

  test('a completed temporary marker can be recovered on restart', () {
    final id = open().installationId;
    close();
    final marker = File(p.join(root.path, 'access-installation.id'));
    marker.renameSync('${marker.path}.tmp');
    expect(open().installationId, id);
    expect(marker.readAsStringSync(), id);
  });

  test(
    'protection changes require the owner and revoke commercial scope',
    () async {
      final local = open();
      final controller = AccessController(local);
      addTearDown(controller.dispose);
      expect(
        await controller.enroll('Owner', password, RecoveryKey.generate()),
        isTrue,
      );
      final owner = controller.profiles.single;
      expect(local.enabled, isTrue);
      expect(await controller.unlock(owner.id, password), isTrue);
      expect(
        await controller.addCashier(password, 'Cashier', '048295'),
        isTrue,
      );
      final cashier = controller.profiles.singleWhere(
        (profile) => profile.role == OperatorRole.cashier,
      );
      expect(await controller.unlock(cashier.id, '048295'), isTrue);
      expect(await controller.setProtection(password, enabled: false), isFalse);
      expect(local.enabled, isTrue);
      controller.lock();
      expect(await controller.unlock(owner.id, password), isTrue);
      final scope = controller.commercialScope();
      expect(
        await controller.setProtection('wrong password', enabled: false),
        isFalse,
      );
      expect(local.enabled, isTrue);
      expect(scope.allows(AccessAction.sell), isTrue);
      expect(await controller.setIdleMinutes(password, 10), isTrue);
      expect(scope.allows(AccessAction.sell), isFalse);
      expect(controller.operator, isNull);
      expect(local.idleMinutes, 10);
      expect(await controller.unlock(owner.id, password), isTrue);
      expect(await controller.setProtection(password, enabled: false), isTrue);
      expect(local.enabled, isFalse);
      expect(local.configured, isTrue);
      expect(await controller.unlock(owner.id, password), isTrue);
      expect(controller.commercialScope().allows(AccessAction.sell), isFalse);
      expect(await controller.setProtection(password, enabled: true), isTrue);
      expect(local.enabled, isTrue);
      expect(controller.operator, isNull);
    },
  );

  test(
    'version 1 access data migrates without resetting owner credentials',
    () async {
      final local = LocalAccessService.create(root, clock);
      final owner = await local.enrollOwner(
        name: 'Owner',
        password: password,
        recoveryKey: RecoveryKey.generate(),
      );
      local.close();
      final raw = sqlite3.open(p.join(root.path, LocalAccessService.fileName));
      try {
        raw.execute('ALTER TABLE access_meta RENAME TO access_meta_new');
        raw.execute(
          'CREATE TABLE access_meta (id INTEGER PRIMARY KEY, recovery_digest TEXT, epoch INTEGER NOT NULL)',
        );
        raw.execute(
          'INSERT INTO access_meta SELECT id,recovery_digest,epoch FROM access_meta_new',
        );
        raw.execute('DROP TABLE access_meta_new');
        raw.execute('PRAGMA user_version=1');
      } finally {
        raw.close();
      }
      final migrated = open();
      expect(migrated.enabled, isTrue);
      expect(migrated.idleMinutes, 5);
      expect((await migrated.authenticate(owner.id, password)).id, owner.id);
    },
  );
}
