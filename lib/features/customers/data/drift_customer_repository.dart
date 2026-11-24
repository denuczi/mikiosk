import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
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
    this._ids,
  );

  final AppDatabase _db;
  final String _storeId;
  final String _deviceId;
  final Currency _currency;
  final Clock _clock;
  final IdGenerator _ids;
  static const pageSize = customerPageSize;

  Customer _map(CustomerRecord row) {
    final currency = Currency(row.currencyCode, row.fractionDigits);
    if (currency != _currency) throw StateError('Customer currency mismatch');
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
    );
  }

  Future<CustomerRecord> _get(String id) => (_db.select(
    _db.customerRecords,
  )..where((t) => t.id.equals(id) & t.storeId.equals(_storeId))).getSingle();

  @override
  Future<CustomerPage> page(String search, int offset) {
    if (offset < 0 || search.length > 254) throw ArgumentError('Invalid page');
    return _db.transaction(() async {
      // Escape LIKE metacharacters. Searches never change SQL structure.
      final literal = search
          .trim()
          .replaceAll('!', '!!')
          .replaceAll('%', '!%')
          .replaceAll('_', '!_');
      final pattern = '%$literal%';
      const where =
          "store_id = ? AND (name LIKE ? ESCAPE '!' OR identification LIKE ? ESCAPE '!' OR phone LIKE ? ESCAPE '!' OR email LIKE ? ESCAPE '!')";
      final args = <Variable<Object>>[
        Variable.withString(_storeId),
        for (var i = 0; i < 4; i++) Variable.withString(pattern),
      ];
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
      return (items: items, total: count.read<int>('total'));
    });
  }

  @override
  Future<Customer> save(CustomerInput details, {Customer? existing}) =>
      _db.transaction(() async {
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
                      t.rowVersion.equals(existing.rowVersion),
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
  }) => _db.transaction(() async {
    final current = _map(await _get(expected.id));
    if (current.rowVersion != expected.rowVersion) {
      throw StateError('Customer changed');
    }
    final next = CustomerBalancePolicy.apply(current.balance, amount, kind);
    final description = note?.trim();
    if (description != null &&
        (description.length > 240 ||
            RegExp(r'[\x00-\x1f\x7f]').hasMatch(description))) {
      throw const FormatException('Invalid account note');
    }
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
    await _db
        .into(_db.customerAccountEntries)
        .insert(
          CustomerAccountEntriesCompanion.insert(
            id: _ids.next(),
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
    return _map(await _get(current.id));
  });

  @override
  Future<List<CustomerAccountEntry>> history(
    String customerId,
    int offset,
  ) async {
    if (offset < 0) throw ArgumentError('Invalid page');
    final customer = _map(await _get(customerId));
    final rows =
        await (_db.select(_db.customerAccountEntries)
              ..where((t) => t.customerId.equals(customerId))
              ..orderBy([(t) => OrderingTerm.desc(t.sequence)])
              ..limit(pageSize + 1, offset: offset))
            .get();
    return rows
        .map(
          (row) => CustomerAccountEntry(
            kind: AccountEntryKind.values.byName(row.kind),
            amount: Money(row.amountMinor, customer.balance.currency),
            balanceAfter: Money(
              row.balanceAfterMinor,
              customer.balance.currency,
            ),
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row.createdAt,
              isUtc: true,
            ),
            note: row.note,
          ),
        )
        .toList(growable: false);
  }
}
