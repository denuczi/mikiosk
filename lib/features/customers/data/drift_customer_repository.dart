import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/commercial_audit.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../domain/customer.dart';

/// Scoped to the configured store and its currency. All writes use optimistic
/// concurrency so a stale form cannot silently replace an account balance.
final class DriftCustomerRepository implements CustomerRepository {
  const DriftCustomerRepository(
    this._db,
    this._storeId,
    this._deviceId,
    this._currency,
    this._clock,
    this._ids, {
    this._currencyEpoch = 0,
    required this._access,
  });
  final CommercialAccess _access;

  final int _currencyEpoch;

  final AppDatabase _db;
  final String _storeId;
  final String _deviceId;
  final Currency _currency;
  final Clock _clock;
  final IdGenerator _ids;
  static const pageSize = customerPageSize;

  Customer _map(CustomerRecord row) {
    final currency = Currency(row.currencyCode, row.fractionDigits);
    if (currency != _currency) {
      throw StateError('Customer currency mismatch');
    }
    return Customer(
      id: row.id,
      details: CustomerInput(
        name: row.name,
        identification: row.identification,
        address: row.address,
        phone: row.phone,
        email: row.email,
      ),
      balance: Money(row.balanceMinor, currency),
      rowVersion: row.rowVersion,
      archived: row.archivedAt != null,
    );
  }

  Future<CustomerRecord> _get(String id) => (_db.select(
    _db.customerRecords,
  )..where((t) => t.id.equals(id) & t.storeId.equals(_storeId))).getSingle();

  static String _where(bool archived) =>
      "store_id = ? AND archived_at IS ${archived ? 'NOT ' : ''}NULL AND (name LIKE ? ESCAPE '!' OR identification LIKE ? ESCAPE '!' OR phone LIKE ? ESCAPE '!' OR email LIKE ? ESCAPE '!')";

  List<Variable<Object>> _searchArgs(String search) {
    if (search.length > 254) throw ArgumentError('Invalid search');
    final literal = search
        .trim()
        .replaceAll('!', '!!')
        .replaceAll('%', '!%')
        .replaceAll('_', '!_');
    return [
      Variable.withString(_storeId),
      for (var i = 0; i < 4; i++) Variable.withString('%$literal%'),
    ];
  }

  Future<int> _revision() async =>
      (await _db
              .customSelect('SELECT revision FROM customer_selection_revision')
              .getSingle())
          .read<int>('revision');

  @override
  Future<CustomerPage> page(
    String search,
    int offset, {
    bool archived = false,
  }) {
    _access.require(AccessAction.manageCustomers);
    if (offset < 0) throw ArgumentError('Invalid page');
    return _db.transaction(() async {
      final where = _where(archived);
      final args = _searchArgs(search);
      final count = await _db
          .customSelect(
            'SELECT COUNT(*) AS total FROM customer_records WHERE $where',
            variables: args,
          )
          .getSingle();
      final rows = await _db
          .customSelect(
            'SELECT * FROM customer_records WHERE $where ORDER BY name COLLATE NOCASE, id LIMIT ? OFFSET ?',
            variables: [
              ...args,
              Variable.withInt(pageSize),
              Variable.withInt(offset),
            ],
          )
          .get();
      final items = <Customer>[];
      for (final row in rows) {
        items.add(_map(_db.customerRecords.map(row.data)));
      }
      return (
        items: items,
        total: count.read<int>('total'),
        revision: await _revision(),
      );
    });
  }

  @override
  Future<Customer> save(CustomerInput details, {Customer? existing}) =>
      _db.transaction(() async {
        _access.require(AccessAction.manageCustomers);
        await requireCurrencyEpoch(_db, _currencyEpoch);
        final now = _clock.nowUtc().millisecondsSinceEpoch;
        if (existing == null) {
          final id = _ids.next();
          await _db
              .into(_db.customerRecords)
              .insert(
                CustomerRecordsCompanion.insert(
                  id: id,
                  storeId: _storeId,
                  name: details.name,
                  identification: Value(details.identification),
                  address: Value(details.address),
                  phone: Value(details.phone),
                  email: Value(details.email),
                  currencyCode: _currency.code,
                  fractionDigits: _currency.fractionDigits,
                  createdAt: now,
                  updatedAt: now,
                  rowVersion: 1,
                ),
              );
          return _map(await _get(id));
        }
        final count =
            await (_db.update(_db.customerRecords)..where(
                  (t) =>
                      t.id.equals(existing.id) &
                      t.storeId.equals(_storeId) &
                      t.rowVersion.equals(existing.rowVersion) &
                      t.archivedAt.isNull(),
                ))
                .write(
                  CustomerRecordsCompanion(
                    name: Value(details.name),
                    identification: Value(details.identification),
                    address: Value(details.address),
                    phone: Value(details.phone),
                    email: Value(details.email),
                    updatedAt: Value(now),
                    rowVersion: Value(existing.rowVersion + 1),
                  ),
                );
        if (count != 1) throw StateError('Customer changed');
        return _map(await _get(existing.id));
      });

  @override
  Future<Customer> postEntry(
    Customer expected,
    AccountEntryKind kind,
    Money amount, {
    String? note,
    OperationApproval? approval,
  }) => _db.transaction(() async {
    _access.require(AccessAction.manageCustomers);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    final current = _map(await _get(expected.id));
    if (current.archived || current.rowVersion != expected.rowVersion) {
      throw StateError('Customer changed');
    }
    final next = CustomerBalancePolicy.apply(current.balance, amount, kind);
    final description = note?.trim();
    if (description != null &&
        (description.length > 240 ||
            RegExp(r'[\x00-\x1f\x7f]').hasMatch(description))) {
      throw const FormatException('Invalid account note');
    }
    final approver = kind == AccountEntryKind.debt
        ? _access.authorize(
            customerDebtApproval(current, amount, description),
            approval,
          )
        : null;
    if (kind == AccountEntryKind.repayment) {
      _access.require(AccessAction.receiveCustomerPayment);
    }
    final actor = _access.captureActor(
      kind == AccountEntryKind.debt
          ? AccessAction.manualCustomerDebt
          : AccessAction.receiveCustomerPayment,
    );
    final now = _clock.nowUtc().millisecondsSinceEpoch;
    final count =
        await (_db.update(_db.customerRecords)..where(
              (t) =>
                  t.id.equals(expected.id) &
                  t.storeId.equals(_storeId) &
                  t.rowVersion.equals(expected.rowVersion),
            ))
            .write(
              CustomerRecordsCompanion(
                balanceMinor: Value(next.minorUnits),
                rowVersion: Value(current.rowVersion + 1),
                updatedAt: Value(now),
              ),
            );
    if (count != 1) throw StateError('Customer changed');
    final entryId = _ids.next();
    await _db
        .into(_db.customerAccountEntries)
        .insert(
          CustomerAccountEntriesCompanion.insert(
            id: entryId,
            customerId: current.id,
            kind: kind.name,
            amountMinor: amount.minorUnits,
            balanceAfterMinor: next.minorUnits,
            sequence: current.rowVersion + 1,
            note: Value(
              description == null || description.isEmpty ? null : description,
            ),
            deviceId: _deviceId,
            createdAt: now,
          ),
        );
    await recordCommercialEvent(
      _db,
      kind: 'customer_${kind.name}',
      resourceId: entryId,
      actor: actor?.snapshot,
      approver: approver?.snapshot,
      occurredAt: now,
    );
    return _map(await _get(current.id));
  });

  /// Check the precise reason before writing, without removing the SQL guards.
  /// The checks and the update run in the same transaction.
  Future<void> _checkArchiveScope(
    String where,
    List<Variable<Object>> args,
  ) async {
    final blocked = await _db
        .customSelect(
          'SELECT 1 FROM customer_records WHERE ($where) AND balance_minor != 0 LIMIT 1',
          variables: args,
        )
        .getSingleOrNull();
    if (blocked != null) {
      throw const CustomerArchiveException(
        CustomerArchiveFailure.outstandingBalance,
      );
    }
    final pending = await _db
        .customSelect(
          "SELECT 1 FROM customer_records WHERE ($where) AND EXISTS ("
          "SELECT 1 FROM checkout_attempt_records c WHERE c.customer_id = customer_records.id "
          "AND c.store_id = customer_records.store_id AND c.state = 'open') LIMIT 1",
          variables: args,
        )
        .getSingleOrNull();
    if (pending != null) {
      throw const CustomerArchiveException(
        CustomerArchiveFailure.pendingCheckout,
      );
    }
  }

  @override
  Future<void> setArchived(Customer expected, {required bool archived}) =>
      _db.transaction(() async {
        _access.require(AccessAction.archiveCustomers);
        await requireCurrencyEpoch(_db, _currencyEpoch);
        final current = _map(await _get(expected.id));
        if (current.rowVersion != expected.rowVersion ||
            current.archived == archived) {
          throw const CustomerArchiveException(
            CustomerArchiveFailure.staleSelection,
          );
        }
        if (archived) {
          await _checkArchiveScope('store_id = ? AND id = ?', [
            Variable.withString(_storeId),
            Variable.withString(expected.id),
          ]);
        }
        final now = _clock.nowUtc().millisecondsSinceEpoch;
        final count =
            await (_db.update(_db.customerRecords)..where(
                  (t) =>
                      t.id.equals(expected.id) &
                      t.storeId.equals(_storeId) &
                      t.rowVersion.equals(expected.rowVersion) &
                      t.balanceMinor.equals(0) &
                      (archived
                          ? t.archivedAt.isNull()
                          : t.archivedAt.isNotNull()),
                ))
                .write(
                  CustomerRecordsCompanion(
                    archivedAt: Value(archived ? now : null),
                    updatedAt: Value(now),
                    rowVersion: Value(expected.rowVersion + 1),
                  ),
                );
        if (count != 1) {
          throw const CustomerArchiveException(
            CustomerArchiveFailure.staleSelection,
          );
        }
      });

  @override
  Future<void> archiveAll(
    String search,
    int expectedCount,
    int expectedRevision,
  ) => _db.transaction(() async {
    _access.require(AccessAction.archiveCustomers);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    if (expectedCount <= 0 || await _revision() != expectedRevision) {
      throw const CustomerArchiveException(
        CustomerArchiveFailure.staleSelection,
      );
    }
    final where = _where(false);
    final args = _searchArgs(search);
    final countBefore = await _db
        .customSelect(
          'SELECT COUNT(*) AS total FROM customer_records WHERE $where',
          variables: args,
        )
        .getSingle();
    if (countBefore.read<int>('total') != expectedCount) {
      throw const CustomerArchiveException(
        CustomerArchiveFailure.staleSelection,
      );
    }
    await _checkArchiveScope(where, args);
    final now = _clock.nowUtc().millisecondsSinceEpoch;
    // One atomic set-based update; the SQL guards remain the last line of defense.
    final count = await _db.customUpdate(
      'UPDATE customer_records SET archived_at = ?, updated_at = ?, row_version = row_version + 1 WHERE $where',
      variables: [Variable.withInt(now), Variable.withInt(now), ...args],
      updates: {_db.customerRecords},
    );
    if (count != expectedCount) {
      throw const CustomerArchiveException(
        CustomerArchiveFailure.staleSelection,
      );
    }
  });

  @override
  Future<List<CustomerAccountEntry>> history(
    String customerId,
    int offset,
  ) async {
    _access.require(AccessAction.manageCustomers);
    if (offset < 0) throw ArgumentError('Invalid page');
    _map(await _get(customerId)); // Verify scope and current account metadata.
    final rows = await _db
        .customSelect(
          '''
SELECT e.*, c.currency_code, c.fraction_digits
FROM customer_account_entries e LEFT JOIN customer_entry_currencies c ON c.entry_id=e.id
WHERE e.customer_id=? ORDER BY e.sequence DESC LIMIT ? OFFSET ?
''',
          variables: [
            Variable.withString(customerId),
            Variable.withInt(pageSize + 1),
            Variable.withInt(offset),
          ],
        )
        .get();
    return rows
        .map((row) {
          final currency = Currency(
            row.read<String>('currency_code'),
            row.read<int>('fraction_digits'),
          );
          return CustomerAccountEntry(
            id: row.read<String>('id'),
            kind: AccountEntryKind.values.byName(row.read<String>('kind')),
            amount: Money(row.read<int>('amount_minor'), currency),
            balanceAfter: Money(row.read<int>('balance_after_minor'), currency),
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('created_at'),
              isUtc: true,
            ),
            note: row.readNullable<String>('note'),
            saleId: row.readNullable<String>('sale_id'),
          );
        })
        .toList(growable: false);
  }
}
