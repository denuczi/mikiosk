import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/customers/data/drift_customer_repository.dart';
import 'package:mikiosk/features/customers/domain/customer.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

void main() {
  const storeId = '59f819be-b15b-4717-b4b3-a09af110feba';
  const deviceId = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  final currency = Currency('USD', 2);
  late Directory directory;
  late File file;
  late AppDatabase db;
  late DriftCustomerRepository repository;

  void open() {
    db = AppDatabase(NativeDatabase(file));
    repository = DriftCustomerRepository(
      db,
      storeId,
      deviceId,
      currency,
      const SystemClock(),
      const UuidV7Generator(),
      access: const CommercialAccess.unprotected(),
    );
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('mikiosk_customers_');
    file = File('${directory.path}/store.sqlite');
    open();
    await DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).create(
      StoreConfiguration(
        id: storeId,
        businessName: 'Shop',
        countryPackId: 'generic',
        countryPackVersion: 1,
        currencyCode: 'USD',
        locale: 'en',
        deviceId: deviceId,
        createdAtUtcMs: 1000,
        updatedAtUtcMs: 1000,
        rowVersion: 1,
      ),
    );
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test(
    'manual debt requires scoped approval; ordinary repayment does not',
    () async {
      const owner = OperatorProfile(
        id: 'owner',
        name: 'Owner',
        role: OperatorRole.owner,
        active: true,
      );
      const cashier = OperatorProfile(
        id: 'cashier',
        name: 'Cashier',
        role: OperatorRole.cashier,
        active: true,
      );
      final access = CommercialAccess.session(
        cashier,
        () => true,
        verifyOwner: (_) async => owner,
      );
      final restricted = DriftCustomerRepository(
        db,
        storeId,
        deviceId,
        currency,
        const SystemClock(),
        const UuidV7Generator(),
        access: access,
      );
      final customer = await restricted.save(CustomerInput(name: 'Ana'));
      final amount = Money(1000, currency);
      await expectLater(
        restricted.postEntry(customer, AccountEntryKind.debt, amount),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final grant = await access.approve(
        customerDebtApproval(customer, amount, 'Test'),
        'test',
      );
      await expectLater(
        restricted.postEntry(
          customer,
          AccountEntryKind.debt,
          Money(2000, currency),
          note: 'Test',
          approval: grant,
        ),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final owed = await restricted.postEntry(
        customer,
        AccountEntryKind.debt,
        amount,
        note: 'Test',
        approval: grant,
      );
      final paid = await restricted.postEntry(
        owed,
        AccountEntryKind.repayment,
        Money(250, currency),
      );
      expect(paid.balance.minorUnits, 750);
      final rows = await db
          .customSelect(
            'SELECT event_kind,operator_name,approver_name FROM commercial_audit_events ORDER BY event_kind',
          )
          .get();
      expect(rows.map((r) => r.read<String>('event_kind')), [
        'customer_debt',
        'customer_repayment',
      ]);
      expect(rows.first.read<String>('approver_name'), 'Owner');
      expect(rows.last.readNullable<String>('approver_name'), isNull);
    },
  );

  test('name is required; optional contact details can be absent', () async {
    expect(() => CustomerInput(name: ' '), throwsFormatException);
    expect(
      () => CustomerInput(name: 'A', email: 'invalid'),
      throwsFormatException,
    );
    final customer = await repository.save(CustomerInput(name: '  Ana  '));
    expect(customer.details.name, 'Ana');
    expect(customer.details.email, isNull);
    expect(customer.balance, Money(0, currency));
  });

  test(
    'debt and repayment preserve a durable ordered account history',
    () async {
      final customer = await repository.save(CustomerInput(name: 'Ana'));
      final owed = await repository.postEntry(
        customer,
        AccountEntryKind.debt,
        Money(1000, currency),
      );
      final paid = await repository.postEntry(
        owed,
        AccountEntryKind.repayment,
        Money(250, currency),
      );
      final edited = await repository.save(
        CustomerInput(name: 'Ana Updated'),
        existing: paid,
      );
      expect(edited.balance, Money(750, currency));
      await db.close();
      open();
      final loaded = (await repository.page('', 0)).items.single;
      expect(loaded.details.name, 'Ana Updated');
      expect(loaded.balance, Money(750, currency));
      final history = await repository.history(loaded.id, 0);
      expect(history.map((entry) => entry.kind), [
        AccountEntryKind.repayment,
        AccountEntryKind.debt,
      ]);
      expect(history.map((entry) => entry.balanceAfter.minorUnits), [
        750,
        1000,
      ]);
    },
  );

  test('rejects stale records, overpayment and currency mismatch', () async {
    final customer = await repository.save(CustomerInput(name: 'Ana'));
    final owed = await repository.postEntry(
      customer,
      AccountEntryKind.debt,
      Money(1000, currency),
    );
    await expectLater(
      repository.postEntry(
        customer,
        AccountEntryKind.debt,
        Money(1000, currency),
      ),
      throwsStateError,
    );
    await expectLater(
      repository.postEntry(
        owed,
        AccountEntryKind.repayment,
        Money(1001, currency),
      ),
      throwsFormatException,
    );
    await expectLater(
      repository.postEntry(
        owed,
        AccountEntryKind.debt,
        Money(10, Currency('EUR', 2)),
      ),
      throwsFormatException,
    );
    expect((await repository.history(customer.id, 0)).length, 1);
    expect(
      (await repository.page('', 0)).items.single.balance.minorUnits,
      1000,
    );
  });

  test('ledger insertion failure rolls back the balance update', () async {
    final customer = await repository.save(CustomerInput(name: 'Ana'));
    await db.customStatement(
      "CREATE TRIGGER fail_customer_entry BEFORE INSERT ON customer_account_entries BEGIN SELECT RAISE(ABORT, 'test'); END",
    );
    await expectLater(
      repository.postEntry(
        customer,
        AccountEntryKind.debt,
        Money(1000, currency),
      ),
      throwsA(isA<SqliteException>()),
    );
    expect((await repository.page('', 0)).items.single.balance.minorUnits, 0);
    expect(await repository.history(customer.id, 0), isEmpty);
  });

  test('search is literal and results are limited to one page', () async {
    for (var i = 0; i < 52; i++) {
      await repository.save(
        CustomerInput(name: 'Customer ${i.toString().padLeft(2, '0')}'),
      );
    }
    await repository.save(CustomerInput(name: 'Percent %'));
    final first = await repository.page('', 0);
    expect(first.total, 53);
    expect(first.items, hasLength(50));
    expect((await repository.page('', 50)).items, hasLength(3));
    expect(
      (await repository.page('%', 0)).items.single.details.name,
      'Percent %',
    );
  });

  test('archive all is atomic, revision checked, and archived clients can be restored', () async {
    final first = await repository.save(CustomerInput(name: 'Ana'));
    final second = await repository.save(CustomerInput(name: 'Bob'));
    final snapshot = await repository.page('', 0);
    final owed = await repository.postEntry(
      second,
      AccountEntryKind.debt,
      Money(100, currency),
    );
    await expectLater(
      repository.archiveAll('', snapshot.total, snapshot.revision),
      throwsA(
        isA<CustomerArchiveException>().having(
          (e) => e.reason,
          'reason',
          CustomerArchiveFailure.staleSelection,
        ),
      ),
    );
    final current = await repository.page('', 0);
    await expectLater(
      repository.archiveAll('', current.total, current.revision),
      throwsA(
        isA<CustomerArchiveException>().having(
          (e) => e.reason,
          'reason',
          CustomerArchiveFailure.outstandingBalance,
        ),
      ),
    );
    expect((await repository.page('', 0)).total, 2);
    await expectLater(
      repository.setArchived(owed, archived: true),
      throwsA(
        isA<CustomerArchiveException>().having(
          (e) => e.reason,
          'reason',
          CustomerArchiveFailure.outstandingBalance,
        ),
      ),
    );
    // The other customer's debt does not block archival of a new zero-balance customer.
    await repository.setArchived(first, archived: true);
    expect((await repository.page('', 0)).items.single.id, owed.id);
    final archived = (await repository.page(
      '',
      0,
      archived: true,
    )).items.single;
    await repository.setArchived(archived, archived: false);
    final paid = await repository.postEntry(
      owed,
      AccountEntryKind.repayment,
      Money(100, currency),
    );
    expect(paid.balance.minorUnits, 0);
    final ready = await repository.page('', 0);
    await repository.archiveAll('', ready.total, ready.revision);
    expect((await repository.page('', 0)).total, 0);
    expect((await repository.page('', 0, archived: true)).total, 2);
    expect(await repository.history(second.id, 0), hasLength(2));
  });

  test('v10 migration preserves customers and account history', () async {
    final customer = await repository.save(CustomerInput(name: 'Ana'));
    await repository.postEntry(
      customer,
      AccountEntryKind.debt,
      Money(125, currency),
    );
    await db.close();
    final legacy = sqlite3.open(file.path);
    try {
      removeV11CustomerCredit(legacy);
      legacy.execute('PRAGMA user_version = 10');
    } finally {
      legacy.close();
      open();
    }
    expect((await repository.page('', 0)).items.single.balance.minorUnits, 125);
    expect((await repository.history(customer.id, 0)).single.saleId, isNull);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );
  });

  test(
    'v9 upgrade retains the configured store and existing stock schema',
    () async {
      await db.close();
      // Remove only the newly added v10 tables from an otherwise complete
      // current schema to reproduce the v9 boundary.
      final legacy = sqlite3.open(file.path);
      try {
        removeV11CustomerCredit(legacy);
        legacy.execute('DROP TABLE customer_account_entries');
        legacy.execute('DROP TABLE customer_records');
        legacy.execute('PRAGMA user_version = 9');
      } finally {
        legacy.close();
      }
      open();
      expect(
        (await DriftStoreConfigurationRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).load())?.id,
        storeId,
      );
      expect((await repository.page('', 0)).total, 0);
      final columns = await db
          .customSelect('PRAGMA table_info(catalog_products)')
          .get();
      expect(
        columns.map((row) => row.read<String>('name')),
        containsAll(['stock_steps', 'reserved_steps']),
      );
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), db.schemaVersion);
    },
  );
}
