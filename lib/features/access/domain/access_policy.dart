/// Fixed operational roles. This policy is not wired into the workspace yet.
enum OperatorRole { owner, cashier }

enum AccessDecision { allowed, ownerApproval, denied }

enum AccessAction {
  sell,
  readCatalog,
  useSavedCarts,
  printReceipt,
  readOperationalSales,
  openCloseCash,
  manageCustomers,
  receiveCustomerPayment,
  manualDiscount,
  refundOrVoid,
  manualCashMovement,
  manualCustomerDebt,
  manageCatalog,
  managePurchases,
  manageExpenses,
  exportBulkData,
  archiveCustomers,
  readProfitability,
  managePromotionsAndTaxes,
  manageStoreSettings,
  manageBackups,
  manageAccess,
  resetStore,
}

AccessDecision accessDecision(OperatorRole? role, AccessAction action) {
  if (role == null) return AccessDecision.denied;
  if (role == OperatorRole.owner) return AccessDecision.allowed;
  return switch (action) {
    AccessAction.sell ||
    AccessAction.readCatalog ||
    AccessAction.useSavedCarts ||
    AccessAction.printReceipt ||
    AccessAction.readOperationalSales ||
    AccessAction.openCloseCash ||
    AccessAction.manageCustomers ||
    AccessAction.receiveCustomerPayment => AccessDecision.allowed,
    AccessAction.manualDiscount ||
    AccessAction.refundOrVoid ||
    AccessAction.manualCashMovement ||
    AccessAction.manualCustomerDebt => AccessDecision.ownerApproval,
    AccessAction.manageCatalog ||
    AccessAction.managePurchases ||
    AccessAction.manageExpenses ||
    AccessAction.exportBulkData ||
    AccessAction.archiveCustomers ||
    AccessAction.readProfitability ||
    AccessAction.managePromotionsAndTaxes ||
    AccessAction.manageStoreSettings ||
    AccessAction.manageBackups ||
    AccessAction.manageAccess ||
    AccessAction.resetStore => AccessDecision.denied,
  };
}

final class OperatorProfile {
  const OperatorProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.active,
  });

  final String id;
  final String name;
  final OperatorRole role;
  final bool active;

  ({String id, String name, String role}) get snapshot =>
      (id: id, name: name, role: role.name);
}

enum AccessIssue {
  invalidInput,
  invalidCredential,
  throttled,
  busy,
  unavailable,
}

final class AccessException implements Exception {
  const AccessException(this.issue, {this.retryAfter});

  final AccessIssue issue;
  final Duration? retryAfter;
}

void validateNewCredential(OperatorRole role, String value) {
  if (value.length > 256) {
    throw const AccessException(AccessIssue.invalidInput);
  }
  if (role == OperatorRole.owner) {
    final length = value.runes.length;
    if (length < 8 || length > 128 || value.trim().isEmpty) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    return;
  }
  if (!RegExp(r'^[0-9]{6,8}$').hasMatch(value) ||
      value.split('').toSet().length == 1 ||
      '01234567890123456789'.contains(value) ||
      '98765432109876543210'.contains(value)) {
    throw const AccessException(AccessIssue.invalidInput);
  }
}
