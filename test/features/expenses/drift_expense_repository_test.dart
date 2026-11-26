import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/features/cash/data/drift_cash_repository.dart';
import 'package:mikiosk/features/expenses/data/drift_expense_repository.dart';
import 'package:mikiosk/features/expenses/domain/expense.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/data/drift_store_currency_change_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/settings/domain/store_currency_change.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

final class _MutableClock implements Clock {
  _MutableClock(this.value);
  DateTime value;
  @override
  DateTime nowUtc() => value.toUtc();
}

void main() {
  final usd = Currency('USD', 2);
  const clock = SystemClock();
  const ids = UuidV7Generator();
  StoreConfiguration configuration() => StoreConfiguration(
    id: '59f819be-b15b-4717-b4b3-a09af110feba',
    businessName: 'Shop',
    countryPackId: 'generic',
    countryPackVersion: 1,
    currencyCode: 'USD',
    locale: 'en',
    deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
    createdAtUtcMs: 1000,
    updatedAtUtcMs: 1000,
    rowVersion: 1,
  );
  Matcher fails(ExpenseFailure reason) => throwsA(
    isA<ExpenseException>().having((e) => e.reason, 'reason', reason),
  );
  group('expenses', () {
    late AppDatabase db;
    late DriftExpenseRepository repository;
    late DriftCashRepository drawer;
    late ExpenseCategory category;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      final store = configuration();
      await DriftStoreConfigurationRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).create(store);
      repository = DriftExpenseRepository(
        db,
        store,
        usd,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      drawer = DriftCashRepository(
        db,
        store,
        usd,
        clock,
        access: const CommercialAccess.unprotected(),
      );
      await repository.createCategory('Rent');
      category = (await repository.categories()).single;
    });
    tearDown(() async => db.close());

    ExpenseInput input({
      PaymentKind payment = PaymentKind.bankTransfer,
      int? session,
      int amount = 100,
      String? id,
    }) => ExpenseInput(
      id: id ?? repository.newId(),
      categoryId: category.id,
      description: 'Paid bill',
      amount: Money(amount, usd),
      payment: payment,
      cashSessionId: session,
      reference: 'Receipt 1',
    );

    test('noncash expense needs no drawer and does not affect cash', () async {
      await repository.record(input());
      expect(await drawer.current(), isNull);
      await drawer.open(Money(1000, usd));
      await repository.record(input(payment: PaymentKind.debitCard));
      expect((await drawer.current())!.expected.minorUnits, 1000);
      expect((await repository.history()).length, 2);
      expect(
        (await repository.history(
          filter: const ExpenseFilter(payment: PaymentKind.debitCard),
        )).length,
        1,
      );
      expect((await repository.history()).first.reference, 'Receipt 1');
    });

    test('cash expense is atomic, linked once, and rejects excessive or stale withdrawals', () async {
      await expectLater(
        repository.record(input(payment: PaymentKind.cash)),
        fails(ExpenseFailure.cashRequired),
      );
      await drawer.open(Money(1000, usd));
      final session = (await drawer.current())!;
      final command = input(
        payment: PaymentKind.cash,
        session: session.id,
        amount: 300,
      );
      await repository.record(command);
      await repository.record(command);
      expect((await drawer.current())!.expected.minorUnits, 700);
      final expense = (await repository.history()).single;
      expect(expense.cashSessionId, session.id);
      expect(
        (await drawer.movements(session)).single.expenseSequence,
        expense.sequence,
      );
      await expectLater(
        repository.record(
          input(payment: PaymentKind.cash, session: session.id, amount: 701),
        ),
        fails(ExpenseFailure.insufficientCash),
      );
      await expectLater(
        repository.record(
          input(payment: PaymentKind.cash, session: session.id + 1),
        ),
        fails(ExpenseFailure.cashRequired),
      );
      await expectLater(
        repository.record(
          input(
            payment: PaymentKind.cash,
            session: session.id,
            amount: 301,
            id: command.id,
          ),
        ),
        fails(ExpenseFailure.stale),
      );
      expect((await repository.history()).length, 1);
      expect((await drawer.current())!.movementCount, 1);
    });

    test('cash expense is blocked during pending checkout but noncash is independent', () async {
      await drawer.open(Money(1000, usd));
      final session = (await drawer.current())!;
      final attempt = repository.newId();
      await db.customStatement(
        "INSERT INTO checkout_attempt_records(id,store_id,draft_id,state,payload,confirmed_count,created_at,updated_at) VALUES (?,?,?,'open','{}',0,1000,1000)",
        [attempt, configuration().id, repository.newId()],
      );
      expect((await repository.cashContext()).pendingCheckout, isTrue);
      await expectLater(
        repository.record(
          input(payment: PaymentKind.cash, session: session.id),
        ),
        fails(ExpenseFailure.pendingCheckout),
      );
      await repository.record(input());
      expect((await drawer.current())!.movementCount, 0);
      await db.customStatement(
        "UPDATE checkout_attempt_records SET state='abandoned' WHERE id=?",
        [attempt],
      );
      await repository.record(
        input(payment: PaymentKind.cash, session: session.id),
      );
      expect((await drawer.current())!.expected.minorUnits, 900);
    });

    test(
      'failed drawer link rolls back the expense and the movement',
      () async {
        await drawer.open(Money(1000, usd));
        final session = (await drawer.current())!;
        await db.customStatement(
          "CREATE TRIGGER fail_expense_link BEFORE INSERT ON expense_cash_links BEGIN SELECT RAISE(ABORT,'test rollback'); END",
        );
        await expectLater(
          repository.record(
            input(payment: PaymentKind.cash, session: session.id),
          ),
          throwsA(anything),
        );
        expect(await repository.history(), isEmpty);
        expect((await drawer.current())!.movementCount, 0);
        expect((await drawer.current())!.expected.minorUnits, 1000);
      },
    );

    test(
      'full cash reversal in a later session preserves the original close',
      () async {
        await drawer.open(Money(1000, usd));
        final first = (await drawer.current())!;
        await repository.record(
          input(payment: PaymentKind.cash, session: first.id, amount: 300),
        );
        final original = (await repository.history()).single;
        final updated = (await drawer.current())!;
        await drawer.close(updated, Money(700, usd), '');
        await expectLater(
          repository.reverse(original, repository.newId(), 'Refund', first.id),
          fails(ExpenseFailure.cashRequired),
        );
        await drawer.open(Money(100, usd));
        final next = (await drawer.current())!;
        final id = repository.newId();
        await repository.reverse(original, id, 'Refund', next.id);
        await repository.reverse(original, id, 'Refund', next.id);
        await expectLater(
          repository.reverse(original, repository.newId(), 'Refund', next.id),
          fails(ExpenseFailure.alreadyReversed),
        );
        expect((await drawer.current())!.expected.minorUnits, 400);
        expect((await drawer.history()).single.expected.minorUnits, 700);
        final history = await repository.history();
        expect(history.first.isReversal, isTrue);
        expect(history.first.originalSequence, original.sequence);
        expect(history.last.reversed, isTrue);
        expect(
          (await drawer.movements(next)).single.expenseSequence,
          history.first.sequence,
        );
        await expectLater(
          db.customStatement('UPDATE expense_records SET amount_minor=1'),
          throwsA(anything),
        );
        await expectLater(
          db.customStatement('DELETE FROM expense_records'),
          throwsA(anything),
        );
        await expectLater(
          db.customStatement(
            'INSERT OR REPLACE INTO expense_records SELECT * FROM expense_records WHERE id=?',
            [original.id],
          ),
          throwsA(anything),
        );
      },
    );

    test(
      'archiving categories preserves history and blocks new expenses',
      () async {
        await repository.record(input());
        await expectLater(
          repository.createCategory(' rent '),
          fails(ExpenseFailure.duplicateCategory),
        );
        await repository.setCategoryArchived(category, true);
        await expectLater(
          repository.record(input()),
          fails(ExpenseFailure.categoryUnavailable),
        );
        final original = (await repository.history(
          filter: ExpenseFilter(categoryId: category.id),
        )).single;
        expect(original.category.archived, isTrue);
        await repository.reverse(original, repository.newId(), 'Refund', null);
        await repository.setCategoryArchived(
          (await repository.categories()).single,
          false,
        );
        await repository.record(input());
        expect((await repository.history()).length, 3);
      },
    );

    test(
      'currency changes preserve originals and reject stale writers',
      () async {
        await repository.record(input());
        final original = (await repository.history()).single;
        final catalog = CountryPackCatalog(
          CountryPack(
            id: 'generic',
            version: 1,
            locale: 'en',
            currency: usd,
            cashRoundingMinorUnits: 1,
            fiscalMode: 'non_fiscal',
          ),
        );
        final target = catalog.packs.firstWhere(
          (p) => p.currency.code == 'JPY',
        );
        final converter = DriftStoreCurrencyChangeRepository(
          db,
          catalog,
          clock,
          access: const CommercialAccess.unprotected(),
        );
        await converter.apply(
          await converter.preview(target, CurrencyConversionRate('2')),
        );
        await expectLater(
          repository.record(input()),
          fails(ExpenseFailure.stale),
        );
        final store = (await DriftStoreConfigurationRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).load())!;
        final fresh = DriftExpenseRepository(
          db,
          store,
          target.currency,
          clock,
          ids,
          access: const CommercialAccess.unprotected(),
        );
        await fresh.reverse(original, fresh.newId(), 'Refund in USD', null);
        await fresh.record(
          ExpenseInput(
            id: fresh.newId(),
            categoryId: category.id,
            description: 'New expense',
            amount: Money(50, target.currency),
            payment: PaymentKind.bankTransfer,
          ),
        );
        final history = await fresh.history();
        expect(history.map((e) => e.amount.currency.code), [
          'JPY',
          'USD',
          'USD',
        ]);
        expect(history[1].amount, original.amount);
        expect(await fresh.currencies(), containsAll([usd, target.currency]));
        expect(
          (await fresh.summary(ExpenseFilter(currency: usd))).net,
          Money(0, usd),
        );
        expect(
          (await fresh.summary(ExpenseFilter(currency: target.currency))).net,
          Money(50, target.currency),
        );
      },
    );

    test('unused categories can be renamed and removed; used names and history are protected', () async {
      await repository.createCategory('Unused');
      final unused = (await repository.categories()).firstWhere(
        (c) => c.name == 'Unused',
      );
      await repository.updateCategory(
        unused,
        'Equipment',
        ExpenseNature.investment,
      );
      final edited = (await repository.categories()).firstWhere(
        (c) => c.id == unused.id,
      );
      expect(edited.name, 'Equipment');
      expect(edited.nature, ExpenseNature.investment);
      await repository.deleteCategory(edited);
      expect((await repository.categories()).map((c) => c.name), ['Rent']);
      await repository.updateCategory(
        category,
        'Rent',
        ExpenseNature.operating,
      );
      await repository.record(input());
      final original = (await repository.history()).single;
      final used = (await repository.categories()).single;
      expect(used.usageCount, 1);
      expect(original.nature, ExpenseNature.operating);
      await expectLater(
        repository.deleteCategory(used),
        fails(ExpenseFailure.categoryInUse),
      );
      await expectLater(
        repository.updateCategory(used, 'New name', ExpenseNature.operating),
        fails(ExpenseFailure.categoryInUse),
      );
      await expectLater(
        db.customStatement('DELETE FROM expense_categories WHERE id=?', [
          used.id,
        ]),
        throwsA(anything),
      );
      await repository.updateCategory(used, 'Rent', ExpenseNature.inventory);
      await repository.record(input());
      await repository.reverse(original, repository.newId(), 'Refund', null);
      final rows = await repository.history();
      expect(rows.map((e) => e.nature), [
        ExpenseNature.operating,
        ExpenseNature.inventory,
        ExpenseNature.operating,
      ]);
      expect((await repository.categories()).single.usageCount, 3);
    });

    test(
      'date bounds, literal search, historical refund and exact summary agree',
      () async {
        final time = _MutableClock(DateTime(2026, 3, 10, 12));
        final dated = DriftExpenseRepository(
          db,
          configuration(),
          usd,
          time,
          ids,
          access: const CommercialAccess.unprotected(),
        );
        await dated.record(
          ExpenseInput(
            id: dated.newId(),
            categoryId: category.id,
            description: 'ÁGUA 100%',
            reference: 'Invoice_42',
            amount: Money(1250, usd),
            payment: PaymentKind.bankTransfer,
          ),
        );
        final original = (await dated.history()).single;
        time.value = DateTime(2026, 4, 1);
        await dated.record(
          ExpenseInput(
            id: dated.newId(),
            categoryId: category.id,
            description: 'Boundary payment',
            amount: Money(50, usd),
            payment: PaymentKind.bankTransfer,
          ),
        );
        time.value = DateTime(2026, 6, 2, 10);
        await dated.reverse(original, dated.newId(), 'Refund', null);
        final march = ExpenseFilter(
          currency: usd,
          fromUtcMs: DateTime(2026, 3).millisecondsSinceEpoch,
          untilUtcMs: DateTime(2026, 4).millisecondsSinceEpoch,
        );
        final june = ExpenseFilter(
          currency: usd,
          fromUtcMs: DateTime(2026, 6).millisecondsSinceEpoch,
          untilUtcMs: DateTime(2026, 7).millisecondsSinceEpoch,
        );
        expect((await dated.summary(march)).net, Money(1250, usd));
        expect((await dated.summary(june)).net, Money(-1250, usd));
        expect(
          (await dated.summary(ExpenseFilter(currency: usd, search: 'água')))
              .net,
          Money(0, usd),
        );
        expect(
          (await dated.history(
            filter: const ExpenseFilter(search: 'Invoice_42'),
          )).length,
          2,
        );
        expect(
          (await dated.history(filter: const ExpenseFilter(search: '%')))
              .length,
          2,
        );
        expect(
          await dated.history(
            filter: const ExpenseFilter(search: 'InvoiceX42'),
          ),
          isEmpty,
        );
        expect(
          (await dated.history(
            filter: ExpenseFilter(search: '#${original.sequence}'),
          )).single.id,
          original.id,
        );
        expect(
          (await dated.history(
            filter: const ExpenseFilter(status: ExpenseStatus.reversed),
          )).single.id,
          original.id,
        );
        expect(
          (await dated.history(
            filter: const ExpenseFilter(status: ExpenseStatus.reversals),
          )).single.isReversal,
          isTrue,
        );
        final monthly = await dated.trend(usd, ExpenseTrendPeriod.sixMonths);
        expect(monthly.length, 6);
        expect(monthly.map((b) => b.net.minorUnits), [
          0,
          0,
          1250,
          50,
          0,
          -1250,
        ]);
        expect(
          (await dated.trend(usd, ExpenseTrendPeriod.threeMonths)).length,
          3,
        );
        expect((await dated.trend(usd, ExpenseTrendPeriod.year)).length, 12);
        expect(
          (await dated.trend(usd, ExpenseTrendPeriod.allYears)).single.net,
          Money(50, usd),
        );
      },
    );

    test(
      'reporting integer overflow fails without modifying expense records',
      () async {
        await repository.record(input(amount: 9223372036854775807));
        await repository.record(input(amount: 1));
        await expectLater(
          repository.summary(ExpenseFilter(currency: usd)),
          throwsA(anything),
        );
        expect((await repository.history()).length, 2);
      },
    );

    test('history is cursor paginated with no duplicate records', () async {
      for (var i = 0; i < ExpenseRepository.pageSize + 3; i++) {
        await repository.record(input());
      }
      final first = await repository.history();
      final second = await repository.history(
        before: first[ExpenseRepository.pageSize - 1].sequence,
      );
      expect(first.length, ExpenseRepository.pageSize + 1);
      expect(second.length, 3);
      final total = await repository.summary(ExpenseFilter(currency: usd));
      expect(total.count, ExpenseRepository.pageSize + 3);
      expect(total.net, Money((ExpenseRepository.pageSize + 3) * 100, usd));
      expect(
        first
            .take(ExpenseRepository.pageSize)
            .map((e) => e.id)
            .toSet()
            .intersection(second.map((e) => e.id).toSet()),
        isEmpty,
      );
    });
  });

  test(
    'v19 migration preserves open cash and creates empty expense tables',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'mikiosk_expenses_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/store.sqlite');
      final initial = AppDatabase(NativeDatabase(file));
      final store = configuration();
      try {
        await DriftStoreConfigurationRepository(
          initial,
          access: const CommercialAccess.unprotected(),
        ).create(store);
        await DriftCashRepository(
          initial,
          store,
          usd,
          clock,
          access: const CommercialAccess.unprotected(),
        ).open(Money(1000, usd));
      } finally {
        await initial.close();
      }
      final legacy = sqlite3.open(file.path);
      try {
        removeV20Expenses(legacy);
        legacy.execute('PRAGMA user_version=19');
      } finally {
        legacy.close();
      }
      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final repository = DriftExpenseRepository(
        reopened,
        store,
        usd,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      expect(await repository.history(), isEmpty);
      expect((await repository.cashContext()).available, Money(1000, usd));
      expect(
        (await reopened.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        reopened.schemaVersion,
      );
      expect(
        await reopened.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test('v20 migration preserves paid expenses and leaves legacy nature unclassified', () async {
    final directory = await Directory.systemTemp.createTemp(
      'mikiosk_expense_reporting_',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/store.sqlite');
    final initial = AppDatabase(NativeDatabase(file));
    final store = configuration();
    try {
      await DriftStoreConfigurationRepository(
        initial,
        access: const CommercialAccess.unprotected(),
      ).create(store);
      final repository = DriftExpenseRepository(
        initial,
        store,
        usd,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      await repository.createCategory('Rent');
      final category = (await repository.categories()).single;
      await repository.record(
        ExpenseInput(
          id: repository.newId(),
          categoryId: category.id,
          description: 'Legacy rent',
          amount: Money(400, usd),
          payment: PaymentKind.bankTransfer,
        ),
      );
    } finally {
      await initial.close();
    }
    final legacy = sqlite3.open(file.path);
    try {
      removeV22Returns(legacy);
      legacy.execute('DROP TRIGGER expense_nature_guard');
      legacy.execute('DROP TRIGGER expense_category_no_delete');
      legacy.execute('DROP TRIGGER expense_category_update_guard');
      legacy.execute('DROP INDEX expense_category_usage');
      legacy.execute('ALTER TABLE expense_records DROP COLUMN nature');
      legacy.execute('ALTER TABLE expense_categories DROP COLUMN nature');
      legacy.execute(
        "CREATE TRIGGER expense_category_no_delete BEFORE DELETE ON expense_categories BEGIN SELECT RAISE(ABORT,'Archive expense categories instead'); END",
      );
      legacy.execute(
        "CREATE TRIGGER expense_category_update_guard BEFORE UPDATE ON expense_categories WHEN NEW.id IS NOT OLD.id OR NEW.store_id IS NOT OLD.store_id OR NEW.name IS NOT OLD.name OR NEW.name_key IS NOT OLD.name_key BEGIN SELECT RAISE(ABORT,'Expense category identity is immutable'); END",
      );
      legacy.execute('PRAGMA user_version=20');
    } finally {
      legacy.close();
    }
    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final repository = DriftExpenseRepository(
      reopened,
      store,
      usd,
      clock,
      ids,
      access: const CommercialAccess.unprotected(),
    );
    final row = (await repository.history()).single;
    expect(row.description, 'Legacy rent');
    expect(row.amount, Money(400, usd));
    expect(row.nature, ExpenseNature.unclassified);
    expect(
      (await repository.summary(ExpenseFilter(currency: usd))).net,
      Money(400, usd),
    );
    expect(
      (await reopened.customSelect('PRAGMA user_version').getSingle())
          .read<int>('user_version'),
      reopened.schemaVersion,
    );
    expect(
      await reopened.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });
}
