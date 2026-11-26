import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/storage_generations.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/features/access/data/access_credentials.dart';
import 'package:mikiosk/features/access/data/local_access_service.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:sqlite3/sqlite3.dart';

final class _Clock implements Clock {
  DateTime time = DateTime.utc(2026, 1, 1);

  @override
  DateTime nowUtc() => time;
}

Matcher _issue(AccessIssue issue) =>
    isA<AccessException>().having((error) => error.issue, 'issue', issue);

void main() {
  const password = 'Tienda42';
  const replacement = 'Local84!';

  test('Argon2id matches independent reference vector', () async {
    expect(
      await deriveCredential('known password 123', 'AAECAwQFBgcICQoLDA0ODw=='),
      'sRbPrjlBqyRLyNHvxfsu23uAN2apSa0io1U1b8mfJUA=',
    );
  });

  test('recovery keys are canonical and tolerate formatting', () {
    final key = RecoveryKey.generate();
    expect(key.value.length, 26);
    expect(recoveryVerifier(key.formatted.toLowerCase()), key.verifier);
    expect(() => recoveryVerifier('A' * 25 + 'B'), throwsFormatException);
  });

  test('credential validation and deny-by-default policy', () {
    expect(
      () => validateNewCredential(OperatorRole.owner, '1234567'),
      throwsA(_issue(AccessIssue.invalidInput)),
    );
    validateNewCredential(OperatorRole.owner, password);
    validateNewCredential(OperatorRole.owner, 'é' * 8);
    validateNewCredential(OperatorRole.owner, 'a' * 128);
    expect(
      () => validateNewCredential(OperatorRole.owner, 'a' * 129),
      throwsA(_issue(AccessIssue.invalidInput)),
    );
    expect(
      () => validateNewCredential(OperatorRole.cashier, '123456'),
      throwsA(_issue(AccessIssue.invalidInput)),
    );
    expect(
      () => validateNewCredential(OperatorRole.cashier, '000000'),
      throwsA(_issue(AccessIssue.invalidInput)),
    );
    validateNewCredential(OperatorRole.cashier, '048295');
    for (final action in AccessAction.values) {
      expect(accessDecision(null, action), AccessDecision.denied);
      expect(
        accessDecision(OperatorRole.owner, action),
        AccessDecision.allowed,
      );
    }
    expect(
      accessDecision(OperatorRole.cashier, AccessAction.sell),
      AccessDecision.allowed,
    );
    expect(
      accessDecision(OperatorRole.cashier, AccessAction.refundOrVoid),
      AccessDecision.ownerApproval,
    );
    expect(
      accessDecision(OperatorRole.cashier, AccessAction.readProfitability),
      AccessDecision.denied,
    );
  });

  group('local security persistence', () {
    late Directory root;
    late _Clock clock;
    LocalAccessService? service;

    setUp(() {
      root = Directory.systemTemp.createTempSync('mikiosk-access-');
      clock = _Clock();
    });
    tearDown(() {
      service?.close();
      service = null;
      root.deleteSync(recursive: true);
    });

    LocalAccessService create() =>
        service = LocalAccessService.create(root, clock);

    void reopen() {
      service!.close();
      service = null;
      service = LocalAccessService.open(root, clock);
    }

    test('missing and corrupt storage do not create an unlocked store', () {
      expect(
        () => LocalAccessService.open(root, clock),
        throwsA(_issue(AccessIssue.unavailable)),
      );
      final file = File('${root.path}/${LocalAccessService.fileName}');
      expect(file.existsSync(), isFalse);
      file.writeAsStringSync('not a database');
      expect(() => LocalAccessService.open(root, clock), throwsException);
      expect(
        () => LocalAccessService.create(root, clock),
        throwsA(isA<FileSystemException>()),
      );
      expect(file.readAsStringSync(), 'not a database');
    });

    test('enrollment, authentication, cashier reset and revocation', () async {
      final access = create();
      expect(access.configured, isFalse);
      final key = RecoveryKey.generate();
      final owner = await access.enrollOwner(
        name: 'Owner',
        password: password,
        recoveryKey: key,
      );
      expect(access.configured, isTrue);
      expect(access.epoch, 1);
      await expectLater(
        access.enrollOwner(name: 'Other', password: password, recoveryKey: key),
        throwsA(_issue(AccessIssue.unavailable)),
      );
      expect(
        (await access.authenticate(owner.id, password)).role,
        OperatorRole.owner,
      );
      final cashier = await access.addCashier(
        ownerPassword: password,
        name: 'Cashier',
        pin: '048295',
      );
      await expectLater(
        access.addCashier(
          ownerPassword: '048295',
          name: 'Other',
          pin: '527403',
        ),
        throwsA(_issue(AccessIssue.invalidCredential)),
      );
      await access.resetCashierPin(
        ownerPassword: password,
        cashierId: cashier.id,
        pin: '527403',
      );
      await expectLater(
        access.authenticate(cashier.id, '048295'),
        throwsA(_issue(AccessIssue.invalidCredential)),
      );
      expect((await access.authenticate(cashier.id, '527403')).id, cashier.id);
      await access.deactivateCashier(
        ownerPassword: password,
        cashierId: cashier.id,
      );
      reopen();
      expect(
        service!.profiles().singleWhere((p) => p.id == cashier.id).active,
        isFalse,
      );
      await expectLater(
        service!.authenticate(cashier.id, '527403'),
        throwsA(_issue(AccessIssue.invalidCredential)),
      );
      expect(service!.epoch, 4);
    });

    test(
      'recovery rotates both credentials atomically and survives restart',
      () async {
        final access = create();
        final oldKey = RecoveryKey.generate();
        final owner = await access.enrollOwner(
          name: 'Owner',
          password: password,
          recoveryKey: oldKey,
        );
        final nextKey = RecoveryKey.generate();
        // Force the last statement to fail; both credential replacements roll back.
        final db = sqlite3.open('${root.path}/${LocalAccessService.fileName}');
        db.execute(
          "CREATE TRIGGER fail_recovery BEFORE INSERT ON access_events WHEN NEW.kind='owner_recovered' BEGIN SELECT RAISE(ABORT,'test'); END",
        );
        await expectLater(
          access.recoverOwner(
            recoveryKey: oldKey.formatted,
            newPassword: replacement,
            newRecoveryKey: nextKey,
          ),
          throwsException,
        );
        db.execute('DROP TRIGGER fail_recovery');
        db.close();
        expect(access.epoch, 1);
        expect((await access.authenticate(owner.id, password)).id, owner.id);
        await access.recoverOwner(
          recoveryKey: oldKey.formatted,
          newPassword: replacement,
          newRecoveryKey: nextKey,
        );
        reopen();
        await expectLater(
          service!.recoverOwner(
            recoveryKey: oldKey.formatted,
            newPassword: password,
            newRecoveryKey: RecoveryKey.generate(),
          ),
          throwsA(_issue(AccessIssue.invalidCredential)),
        );
        await expectLater(
          service!.authenticate(owner.id, password),
          throwsA(_issue(AccessIssue.invalidCredential)),
        );
        expect(
          (await service!.authenticate(owner.id, replacement)).id,
          owner.id,
        );
        expect(service!.epoch, 2);
      },
    );

    test(
      'throttling persists across restart and rejects clock rollback',
      () async {
        final access = create();
        final owner = await access.enrollOwner(
          name: 'Owner',
          password: password,
          recoveryKey: RecoveryKey.generate(),
        );
        for (var i = 0; i < 5; i++) {
          // Overlong inputs exercise the same attempt accounting without KDF cost.
          await expectLater(
            access.authenticate(owner.id, 'x' * 257),
            throwsA(_issue(AccessIssue.invalidCredential)),
          );
        }
        reopen();
        await expectLater(
          service!.authenticate(owner.id, password),
          throwsA(_issue(AccessIssue.throttled)),
        );
        clock.time = clock.time.subtract(const Duration(minutes: 1));
        await expectLater(
          service!.authenticate(owner.id, password),
          throwsA(_issue(AccessIssue.throttled)),
        );
        clock.time = clock.time.add(const Duration(seconds: 90));
        expect((await service!.authenticate(owner.id, password)).id, owner.id);
      },
    );

    test(
      'business generation replacement leaves access state unchanged',
      () async {
        final access = create();
        final owner = await access.enrollOwner(
          name: 'Owner',
          password: password,
          recoveryKey: RecoveryKey.generate(),
        );
        final storage = StorageGenerations(root);
        final generation = storage.stage();
        final business = sqlite3.open(
          '${generation.path}/${StorageGenerations.databaseName}',
        );
        business.execute('CREATE TABLE sales (id INTEGER PRIMARY KEY)');
        business.close();
        storage.activate(generation, reset: false);
        expect(storage.prepareStartup()!.path, generation.path);
        reopen();
        expect(service!.epoch, 1);
        expect((await service!.authenticate(owner.id, password)).id, owner.id);
      },
    );

    test('unsupported credential version is rejected on reopen', () async {
      final access = create();
      await access.enrollOwner(
        name: 'Owner',
        password: password,
        recoveryKey: RecoveryKey.generate(),
      );
      access.close();
      service = null;
      final db = sqlite3.open('${root.path}/${LocalAccessService.fileName}');
      db.execute('UPDATE operators SET version=999');
      db.close();
      expect(() => LocalAccessService.open(root, clock), throwsFormatException);
    });

    test('concurrent verification does not allocate another KDF', () async {
      final access = create();
      final owner = await access.enrollOwner(
        name: 'Owner',
        password: password,
        recoveryKey: RecoveryKey.generate(),
      );
      final pending = access.authenticate(owner.id, password);
      await expectLater(
        access.authenticate(owner.id, password),
        throwsA(_issue(AccessIssue.busy)),
      );
      expect(
        () => LocalAccessService.open(root, clock),
        throwsA(_issue(AccessIssue.busy)),
      );
      expect((await pending).id, owner.id);
    });
  });
}
