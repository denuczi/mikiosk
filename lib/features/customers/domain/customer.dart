import '../../access/domain/access_policy.dart';
import '../../access/domain/commercial_access.dart';

import '../../../core/domain/money.dart';

/// Identity and contact data are independent of accounting operations.
final class CustomerInput {
  CustomerInput({
    required String name,
    String? identification,
    String? address,
    String? phone,
    String? email,
  }) : name =
           _field(name, 120) ?? (throw const FormatException('Name required')),
       identification = _field(identification, 80),
       address = _field(address, 240),
       phone = _field(phone, 60),
       email = _field(email, 254) {
    final value = this.email;
    if (value != null &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      throw const FormatException('Invalid email');
    }
  }

  final String name;
  final String? identification;
  final String? address;
  final String? phone;
  final String? email;

  static String? _field(String? raw, int limit) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (value.length > limit || RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
      throw const FormatException('Invalid customer field');
    }
    return value;
  }
}

final class Customer {
  const Customer({
    required this.id,
    required this.details,
    required this.balance,
    required this.rowVersion,
    this.archived = false,
  });

  final String id;
  final CustomerInput details;
  final Money balance;
  final int rowVersion;
  final bool archived;
}

enum AccountEntryKind { debt, repayment }

final class CustomerAccountEntry {
  const CustomerAccountEntry({
    required this.kind,
    required this.amount,
    required this.balanceAfter,
    required this.createdAt,
    this.note,
    this.saleId,
    this.id,
  });
  final AccountEntryKind kind;
  final Money amount;
  final Money balanceAfter;
  final DateTime createdAt;
  final String? note;
  final String? saleId, id;
}

/// The ledger accepts positive amounts; its type determines the direction.
abstract final class CustomerBalancePolicy {
  static Money apply(Money balance, Money amount, AccountEntryKind kind) {
    if (balance.currency != amount.currency ||
        amount.minorUnits <= 0 ||
        balance.minorUnits < 0) {
      throw const FormatException('Invalid account amount');
    }
    final next = switch (kind) {
      AccountEntryKind.debt => balance + amount,
      AccountEntryKind.repayment => balance - amount,
    };
    if (next.minorUnits < 0) {
      throw const FormatException('Repayment exceeds outstanding balance');
    }
    return next;
  }
}

enum CustomerArchiveFailure {
  outstandingBalance,
  pendingCheckout,
  staleSelection,
}

/// A business-rule refusal, distinct from storage or connectivity failures.
final class CustomerArchiveException implements Exception {
  const CustomerArchiveException(this.reason);
  final CustomerArchiveFailure reason;
}

typedef CustomerPage = ({List<Customer> items, int total, int revision});

abstract interface class CustomerRepository {
  Future<CustomerPage> page(String search, int offset, {bool archived = false});
  Future<void> setArchived(Customer expected, {required bool archived});
  Future<void> archiveAll(
    String search,
    int expectedCount,
    int expectedRevision,
  );
  Future<Customer> save(CustomerInput details, {Customer? existing});
  Future<Customer> postEntry(
    Customer expected,
    AccountEntryKind kind,
    Money amount, {
    String? note,
    OperationApproval? approval,
  });
  Future<List<CustomerAccountEntry>> history(String customerId, int offset);
}

const customerPageSize = 50;

ApprovalRequest customerDebtApproval(
  Customer customer,
  Money amount,
  String? note,
) => ApprovalRequest(AccessAction.manualCustomerDebt, [
  customer.id,
  customer.rowVersion,
  customer.balance.minorUnits,
  amount.currency.code,
  amount.currency.fractionDigits,
  amount.minorUnits,
  note?.trim() ?? '',
]);
