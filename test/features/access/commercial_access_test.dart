import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/domain/commercial_access.dart';

void main() {
  const cashier = OperatorProfile(
    id: 'cashier',
    name: 'Cashier',
    role: OperatorRole.cashier,
    active: true,
  );
  test('legacy access is explicit and locked access denies every action', () {
    for (final action in AccessAction.values) {
      expect(const CommercialAccess.unprotected().allows(action), isTrue);
      expect(const CommercialAccess.locked().allows(action), isFalse);
    }
  });
  test('cashier can sell, collect payments and open or close cash', () {
    final access = CommercialAccess.session(cashier, () => true);
    for (final action in [
      AccessAction.sell,
      AccessAction.readCatalog,
      AccessAction.useSavedCarts,
      AccessAction.printReceipt,
      AccessAction.openCloseCash,
      AccessAction.receiveCustomerPayment,
    ]) {
      expect(access.allows(action), isTrue);
    }
    for (final action in [
      AccessAction.manualDiscount,
      AccessAction.refundOrVoid,
      AccessAction.manualCashMovement,
      AccessAction.manualCustomerDebt,
    ]) {
      expect(access.decision(action), AccessDecision.ownerApproval);
      expect(
        () => access.require(action),
        throwsA(isA<CommercialAccessDenied>()),
      );
    }
    for (final action in [
      AccessAction.readProfitability,
      AccessAction.manageCatalog,
      AccessAction.managePurchases,
      AccessAction.manageExpenses,
      AccessAction.exportBulkData,
      AccessAction.manageBackups,
    ]) {
      expect(access.decision(action), AccessDecision.denied);
    }
  });
  test(
    'one-shot approval binds request, action and scope without elevating role',
    () async {
      const owner = OperatorProfile(
        id: 'owner',
        name: 'Owner',
        role: OperatorRole.owner,
        active: true,
      );
      var current = true;
      final scope = CommercialAccess.session(
        cashier,
        () => current,
        verifyOwner: (_) async => owner,
      );
      final other = CommercialAccess.session(
        cashier,
        () => current,
        verifyOwner: (_) async => owner,
      );
      final request = ApprovalRequest(AccessAction.refundOrVoid, ['sale', 100]);
      final grant = await scope.approve(request, 'test');
      expect(scope.allows(AccessAction.refundOrVoid), isFalse);
      expect(
        () => other.authorize(request, grant),
        throwsA(isA<CommercialAccessDenied>()),
      );
      expect(
        () => scope.authorize(
          ApprovalRequest(AccessAction.refundOrVoid, ['sale', 200]),
          grant,
        ),
        throwsA(isA<CommercialAccessDenied>()),
      );
      expect(
        () => scope.authorize(
          ApprovalRequest(AccessAction.manageCatalog, ['sale', 100]),
          grant,
        ),
        throwsA(isA<CommercialAccessDenied>()),
      );
      expect(scope.authorize(request, grant)?.id, owner.id);
      expect(
        () => scope.authorize(request, grant),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final revoked = await scope.approve(request, 'test');
      current = false;
      expect(
        () => scope.authorize(request, revoked),
        throwsA(isA<CommercialAccessDenied>()),
      );
      expect(scope.actor, isNull);
    },
  );
  test(
    'no verifier or a non-owner verifier cannot issue an approval',
    () async {
      final request = ApprovalRequest(AccessAction.manualDiscount, [100]);
      final noVerifier = CommercialAccess.session(cashier, () => true);
      final wrong = CommercialAccess.session(
        cashier,
        () => true,
        verifyOwner: (_) async => cashier,
      );
      await expectLater(
        noVerifier.approve(request, 'test'),
        throwsA(isA<CommercialAccessDenied>()),
      );
      await expectLater(
        wrong.approve(request, 'test'),
        throwsA(isA<CommercialAccessDenied>()),
      );
    },
  );
  test('revoked scope cannot retain commercial permissions', () {
    var current = true;
    final access = CommercialAccess.session(cashier, () => current);
    expect(access.allows(AccessAction.sell), isTrue);
    current = false;
    expect(
      () => access.require(AccessAction.sell),
      throwsA(isA<CommercialAccessDenied>()),
    );
  });
}
