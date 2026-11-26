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
