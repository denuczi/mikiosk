import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/features/access/data/access_credentials.dart';
import 'package:mikiosk/features/access/data/local_access_service.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/presentation/access_controller.dart';

void main() {
  const password = 'a memorable owner passphrase';
  const newPassword = 'a different owner passphrase';
  late Directory directory;
  late LocalAccessService service;
  late AccessController controller;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('mikiosk-access-session-');
    service = LocalAccessService.create(directory, const SystemClock());
    controller = AccessController(service);
  });

  tearDown(() {
    controller.dispose();
    service.close();
    directory.deleteSync(recursive: true);
  });

  Future<OperatorProfile> enroll() async {
    expect(
      await controller.enroll('Owner', password, RecoveryKey.generate()),
      isTrue,
    );
    expect(controller.operator, isNull);
    return controller.profiles.single;
  }

  test(
    'enrollment does not silently authenticate, locking clears the session',
    () async {
      final owner = await enroll();
      expect(await controller.unlock(owner.id, 'wrong'), isFalse);
      expect(controller.failure?.issue, AccessIssue.invalidCredential);
      expect(await controller.unlock(owner.id, password), isTrue);
      expect(controller.canManage, isTrue);
      controller.lock();
      expect(controller.operator, isNull);
      expect(controller.canManage, isFalse);
    },
  );

  test('locking during authentication cannot resurrect the session', () async {
    final owner = await enroll();
    final pending = controller.unlock(owner.id, password);
    expect(controller.busy, isTrue);
    expect(await controller.unlock(owner.id, password), isFalse);
    controller.lock();
    expect(await pending, isFalse);
    expect(controller.operator, isNull);
  });

  test('cashier cannot manage access even with an owner password', () async {
    final owner = await enroll();
    expect(await controller.unlock(owner.id, password), isTrue);
    expect(await controller.addCashier(password, 'Cashier', '048295'), isTrue);
    expect(controller.operator, isNull);
    final cashier = controller.profiles.singleWhere(
      (profile) => profile.role == OperatorRole.cashier,
    );
    expect(await controller.unlock(cashier.id, '048295'), isTrue);
    expect(controller.canManage, isFalse);
    expect(await controller.changePassword(password, newPassword), isFalse);
    expect(controller.failure?.issue, AccessIssue.invalidCredential);
    controller.lock();
    expect(await controller.unlock(owner.id, password), isTrue);
    expect(await controller.deactivate(password, cashier.id), isTrue);
    expect(controller.operator, isNull);
    expect(await controller.unlock(cashier.id, '048295'), isFalse);
  });

  test('real owner authentication issues a grant without switching cashier session', () async {
    final owner = await enroll();
    expect(await controller.unlock(owner.id, password), isTrue);
    expect(await controller.addCashier(password, 'Cashier', '048295'), isTrue);
    final cashier = controller.profiles.singleWhere(
      (profile) => profile.role == OperatorRole.cashier,
    );
    expect(await controller.unlock(cashier.id, '048295'), isTrue);
    final scope = controller.commercialScope();
    expect(identical(scope, controller.commercialScope()), isTrue);
    final request = ApprovalRequest(AccessAction.refundOrVoid, ['sale', 100]);
    await expectLater(
      controller.approveOperation(scope, request, 'wrong'),
      throwsA(isA<AccessException>()),
    );
    final grant = await controller.approveOperation(scope, request, password);
    expect(controller.operator?.id, cashier.id);
    expect(controller.canManage, isFalse);
    expect(scope.authorize(request, grant)?.id, owner.id);
    final revoked = await controller.approveOperation(scope, request, password);
    controller.lock();
    expect(
      () => scope.authorize(request, revoked),
      throwsA(isA<CommercialAccessDenied>()),
    );
  });

  test('recovery rotates credentials and requires a new login', () async {
    final key = RecoveryKey.generate();
    expect(await controller.enroll('Owner', password, key), isTrue);
    final owner = controller.profiles.single;
    final replacement = RecoveryKey.generate();
    expect(
      await controller.recover(key.formatted, newPassword, replacement),
      isTrue,
    );
    expect(controller.operator, isNull);
    expect(
      await controller.recover(key.formatted, password, RecoveryKey.generate()),
      isFalse,
    );
    expect(await controller.unlock(owner.id, password), isFalse);
    expect(await controller.unlock(owner.id, newPassword), isTrue);
  });

  test('idle timer locks an authenticated session', () async {
    controller.dispose();
    controller = AccessController(
      service,
      idleTimeout: const Duration(milliseconds: 50),
    );
    final owner = await enroll();
    expect(await controller.unlock(owner.id, password), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(controller.operator, isNull);
  });

  test('disposing during verification prevents stale session publication', () async {
    final owner = await enroll();
    final pending = controller.unlock(owner.id, password);
    controller.dispose();
    expect(await pending, isFalse);
    expect(controller.operator, isNull);
    // The test owns the service and must close only after pending work settles.
    controller = AccessController(service);
  });
}
