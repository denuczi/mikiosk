import 'dart:convert';
import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/customers/data/drift_customer_repository.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/catalog_commands.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/customers/domain/customer.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/promotions/data/drift_promotion_repository.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/sales/data/drift_draft_repository.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/data/drift_store_currency_change_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/settings/domain/store_currency_change.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

void main() {
  const storeId = '59f819be-b15b-4717-b4b3-a09af110feba';
  const deviceId = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  const productId = '69f819be-b15b-4717-b4b3-a09af110feba';
  const promoId = '79f819be-b15b-4717-b4b3-a09af110feba';
  final usd = Currency('USD', 2);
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
  final jpy = catalog.packs.firstWhere((p) => p.currency.code == 'JPY');
  final kwd = catalog.packs.firstWhere((p) => p.currency.code == 'KWD');
  final rate = CurrencyConversionRate('2');
  late AppDatabase db;
  late DriftStoreCurrencyChangeRepository repository;
  late DriftStoreConfigurationRepository stores;

  StoreConfiguration configuration() => StoreConfiguration(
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
  );

  Future<void> seed() async {
    await stores.create(configuration());
    await db
        .into(db.catalogProducts)
        .insert(
          CatalogProductsCompanion.insert(
            id: productId,
            name: 'Coffee',
            priceMinor: 125,
            costMinor: const Value(50),
            stockSteps: const Value(3),
            currencyCode: 'USD',
            currencyFractionDigits: 2,
            deviceId: deviceId,
            createdAt: 1000,
            updatedAt: 1000,
            rowVersion: 1,
          ),
        );
    await db
        .into(db.discountRules)
        .insert(
          DiscountRulesCompanion.insert(
            id: promoId,
            name: 'Offer',
            scope: 'order',
            kind: 'fixed',
            value: 75,
            currencyCode: 'USD',
            currencyFractionDigits: 2,
            minimumSubtotalMinor: 200,
            deviceId: deviceId,
            createdAt: 1000,
            updatedAt: 1000,
            rowVersion: 1,
          ),
        );
  }

  DriftCustomerRepository customers(
    Currency currency, {
    int currencyEpoch = 0,
  }) => DriftCustomerRepository(
    db,
    storeId,
    deviceId,
    currency,
    const SystemClock(),
    const UuidV7Generator(),
    currencyEpoch: currencyEpoch,
    access: const CommercialAccess.unprotected(),
  );
  group('currency conversion', () {
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      stores = DriftStoreConfigurationRepository(
        db,
        access: const CommercialAccess.unprotected(),
      );
      repository = DriftStoreCurrencyChangeRepository(
        db,
        catalog,
        const SystemClock(),
        access: const CommercialAccess.unprotected(),
      );
      await seed();
    });
    tearDown(() async => db.close());

    test('exact conversion across scales and bounded amounts', () {
      expect(rate.convert(Money(125, usd), jpy.currency).minorUnits, 3);
      expect(
        CurrencyConversionRate('0,5')
            .convert(Money(1, usd), kwd.currency)
            .minorUnits,
        5,
      );
      expect(() => CurrencyConversionRate('0'), throwsFormatException);
      expect(() => CurrencyConversionRate('1e3'), throwsFormatException);
      expect(
        () =>
            CurrencyConversionRate('999999999999')
                .convert(Money(9223372036854775807, usd), kwd.currency),
        throwsFormatException,
      );
    });

    test(
      'conversion preserves stock and append-only price and account currencies',
      () async {
        final oldCustomers = customers(usd);
        final customer = await oldCustomers.save(CustomerInput(name: 'Ana'));
        final owed = await oldCustomers.postEntry(
          customer,
          AccountEntryKind.debt,
          Money(100, usd),
        );
        await oldCustomers.postEntry(
          owed,
          AccountEntryKind.repayment,
          Money(100, usd),
        );
        final preview = await repository.preview(jpy, rate);
        expect(preview.samples.single.after, Money(3, jpy.currency));
        await repository.apply(preview);
        final store = (await stores.load())!;
        expect(store.id, storeId);
        expect(store.businessName, 'Shop');
        expect(store.currencyCode, 'JPY');
        final product = await db.select(db.catalogProducts).getSingle();
        expect(product.priceMinor, 3);
        expect(product.costMinor, 1);
        expect(product.stockSteps, 3);
        final promo = await db.select(db.discountRules).getSingle();
        expect(promo.value, 2);
        expect(promo.minimumSubtotalMinor, 4);
        expect(
          (await db.select(db.productPriceRecords).get()).map(
            (r) => r.currencyCode,
          ),
          containsAll(['USD', 'JPY']),
        );
        final current = customers(
          jpy.currency,
          currencyEpoch: store.currencyEpoch,
        );
        final loaded = (await current.page('', 0)).items.single;
        expect(loaded.balance, Money(0, jpy.currency));
        expect(
          (await current.history(customer.id, 0)).map((e) => e.amount.currency),
          everyElement(usd),
        );
        final newDebt = await current.postEntry(
          loaded,
          AccountEntryKind.debt,
          Money(2, jpy.currency),
        );
        await current.postEntry(
          newDebt,
          AccountEntryKind.repayment,
          Money(2, jpy.currency),
        );
        await repository.apply(
          await repository.preview(kwd, CurrencyConversionRate('1')),
        );
        expect(
          (await customers(
            kwd.currency,
            currencyEpoch: (await stores.load())!.currencyEpoch,
          ).history(customer.id, 0)).map((e) => e.amount.currency.code),
          ['JPY', 'JPY', 'USD', 'USD'],
        );
        expect(
          await db.customSelect('SELECT * FROM store_currency_changes').get(),
          hasLength(2),
        );
      },
    );

    test(
      'outstanding balance and nonempty or parked drafts block conversion',
      () async {
        final account = customers(usd);
        final customer = await account.save(CustomerInput(name: 'Ana'));
        final owed = await account.postEntry(
          customer,
          AccountEntryKind.debt,
          Money(100, usd),
        );
        await expectLater(
          repository.preview(jpy, rate),
          throwsA(
            isA<CurrencyChangeException>().having(
              (e) => e.reason,
              'reason',
              CurrencyChangeFailure.debt,
            ),
          ),
        );
        await account.postEntry(
          owed,
          AccountEntryKind.repayment,
          Money(100, usd),
        );
        await db
            .into(db.savedDraftRecords)
            .insert(
              SavedDraftRecordsCompanion.insert(
                id: '89f819be-b15b-4717-b4b3-a09af110feba',
                storeId: storeId,
                title: 'Parked',
                state: 'parked',
                payload: jsonEncode({
                  'schema': 1,
                  'currency': 'USD',
                  'fractionDigits': 2,
                  'orderDiscount': 0,
                  'lines': [],
                }),
                createdAt: 1000,
                updatedAt: 1000,
                rowVersion: 1,
              ),
            );
        await expectLater(
          repository.preview(jpy, rate),
          throwsA(
            isA<CurrencyChangeException>().having(
              (e) => e.reason,
              'reason',
              CurrencyChangeFailure.drafts,
            ),
          ),
        );
        expect((await stores.load())!.currencyCode, 'USD');
      },
    );

    test(
      'empty active draft is removed only on successful conversion',
      () async {
        await db
            .into(db.savedDraftRecords)
            .insert(
              SavedDraftRecordsCompanion.insert(
                id: '89f819be-b15b-4717-b4b3-a09af110feba',
                storeId: storeId,
                title: 'Active',
                state: 'active',
                payload: jsonEncode({
                  'schema': 1,
                  'currency': 'USD',
                  'fractionDigits': 2,
                  'orderDiscount': 0,
                  'lines': [],
                }),
                createdAt: 1000,
                updatedAt: 1000,
                rowVersion: 1,
              ),
            );
        final preview = await repository.preview(jpy, rate);
        expect(await db.select(db.savedDraftRecords).get(), hasLength(1));
        await repository.apply(preview);
        expect(await db.select(db.savedDraftRecords).get(), isEmpty);
        expect((await stores.load())!.currencyCode, 'JPY');
      },
    );

    test(
      'stale previews and failed writes do not change currency or history',
      () async {
        final preview = await repository.preview(jpy, rate);
        await db
            .update(db.catalogProducts)
            .write(
              const CatalogProductsCompanion(
                priceMinor: Value(200),
                rowVersion: Value(2),
              ),
            );
        await expectLater(
          repository.apply(preview),
          throwsA(
            isA<CurrencyChangeException>().having(
              (e) => e.reason,
              'reason',
              CurrencyChangeFailure.stale,
            ),
          ),
        );
        final fresh = await repository.preview(jpy, rate);
        await db.customStatement(
          "CREATE TRIGGER reject_conversion BEFORE UPDATE ON discount_rules BEGIN SELECT RAISE(ABORT, 'test'); END",
        );
        await expectLater(repository.apply(fresh), throwsA(anything));
        expect((await stores.load())!.currencyCode, 'USD');
        expect(
          (await db.select(db.catalogProducts).getSingle()).priceMinor,
          200,
        );
        expect(
          await db.customSelect('SELECT * FROM store_currency_changes').get(),
          isEmpty,
        );
        expect(
          (await db.select(db.productPriceRecords).get()).map(
            (r) => r.currencyCode,
          ),
          everyElement('USD'),
        );
      },
    );

    test(
      'obsolete writes and a replay are rejected after conversion',
      () async {
        final preview = await repository.preview(jpy, rate);
        await repository.apply(preview);
        await expectLater(
          repository.apply(preview),
          throwsA(isA<CurrencyChangeException>()),
        );
        await expectLater(
          db
              .update(db.catalogProducts)
              .write(
                const CatalogProductsCompanion(
                  currencyCode: Value('USD'),
                  currencyFractionDigits: Value(2),
                ),
              ),
          throwsA(anything),
        );
        await expectLater(
          db.customStatement('DELETE FROM store_currency_changes'),
          throwsA(anything),
        );
        expect((await stores.load())!.currencyCode, 'JPY');
      },
    );

    test(
      'deleted promotion is preserved and no longer blocks conversion',
      () async {
        await db
            .update(db.discountRules)
            .write(
              const DiscountRulesCompanion(
                value: Value(1),
                deletedAt: Value(2000),
              ),
            );
        final preview = await repository.preview(jpy, rate);
        expect(preview.promotions, 0);
        await repository.apply(preview);
        final archived = await db.select(db.discountRules).getSingle();
        expect(archived.currencyCode, 'USD');
        expect(archived.value, 1);
        await expectLater(
          db
              .update(db.discountRules)
              .write(const DiscountRulesCompanion(value: Value(2))),
          throwsA(anything),
        );
        await repository.apply(
          await repository.preview(
            kwd,
            CurrencyConversionRate('1', nominal: true),
          ),
        );
        expect(
          (await db.select(db.discountRules).getSingle()).currencyCode,
          'USD',
        );
      },
    );

    test(
      'positive price, cost, fixed discount and minimum cannot become zero',
      () async {
        Future<void> rejects(CurrencyChangeFailure reason) async {
          await expectLater(
            repository.preview(jpy, rate),
            throwsA(
              isA<CurrencyChangeException>()
                  .having((e) => e.reason, 'reason', reason)
                  .having((e) => e.recordName, 'record', isNotEmpty),
            ),
          );
          expect((await stores.load())!.currencyCode, 'USD');
          expect(
            await db.customSelect('SELECT * FROM store_currency_changes').get(),
            isEmpty,
          );
        }

        await db
            .update(db.catalogProducts)
            .write(const CatalogProductsCompanion(priceMinor: Value(1)));
        await rejects(CurrencyChangeFailure.zeroPrice);
        // An intentionally free product is allowed, but its positive cost cannot vanish.
        await db
            .update(db.catalogProducts)
            .write(
              const CatalogProductsCompanion(
                priceMinor: Value(0),
                costMinor: Value(1),
              ),
            );
        await rejects(CurrencyChangeFailure.zeroCost);
        await db
            .update(db.catalogProducts)
            .write(const CatalogProductsCompanion(costMinor: Value(0)));
        await db
            .update(db.discountRules)
            .write(const DiscountRulesCompanion(value: Value(1)));
        await rejects(CurrencyChangeFailure.zeroDiscount);
        await db
            .update(db.discountRules)
            .write(
              const DiscountRulesCompanion(
                value: Value(75),
                minimumSubtotalMinor: Value(1),
              ),
            );
        await rejects(CurrencyChangeFailure.zeroMinimum);
        await db
            .update(db.discountRules)
            .write(
              const DiscountRulesCompanion(minimumSubtotalMinor: Value(0)),
            );
        await repository.apply(await repository.preview(jpy, rate));
        expect((await db.select(db.catalogProducts).getSingle()).priceMinor, 0);
      },
    );

    test('v18 records audit method and exact promotion values', () async {
      await repository.apply(
        await repository.preview(
          jpy,
          CurrencyConversionRate('1', nominal: true),
        ),
      );
      final detail = await db
          .customSelect('SELECT * FROM currency_change_details')
          .getSingle();
      expect(detail.read<String>('method'), 'nominal');
      final promotion = await db
          .customSelect('SELECT * FROM currency_promotion_changes')
          .getSingle();
      expect(promotion.read<int>('before_value'), 75);
      expect(promotion.read<int>('after_value'), 1);
      expect(promotion.read<int>('before_minimum'), 200);
      expect(promotion.read<int>('after_minimum'), 2);
      await expectLater(
        db.customStatement('DELETE FROM currency_promotion_changes'),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement(
          "UPDATE currency_change_details SET method='manual'",
        ),
        throwsA(anything),
      );
    });

    test(
      'currency guards work before first change and epoch rejects ABA commands',
      () async {
        await expectLater(
          db
              .update(db.catalogProducts)
              .write(
                const CatalogProductsCompanion(
                  currencyCode: Value('JPY'),
                  currencyFractionDigits: Value(0),
                ),
              ),
          throwsA(anything),
        );
        await expectLater(
          db
              .update(db.storeProfiles)
              .write(const StoreProfilesCompanion(currencyCode: Value('JPY'))),
          throwsA(anything),
        );
        final oldEpoch = (await stores.load())!.currencyEpoch;
        final commands = CatalogCommands(
          repository: DriftCatalogRepository(
            db,
            const UuidV7Generator(),
            currencyEpoch: oldEpoch,
            access: const CommercialAccess.unprotected(),
          ),
          clock: const SystemClock(),
          ids: const UuidV7Generator(),
          currency: usd,
          deviceId: deviceId,
        );
        final oldCustomers = DriftCustomerRepository(
          db,
          storeId,
          deviceId,
          usd,
          const SystemClock(),
          const UuidV7Generator(),
          currencyEpoch: oldEpoch,
          access: const CommercialAccess.unprotected(),
        );
        final oldDrafts = DriftDraftRepository(
          db,
          currencyEpoch: oldEpoch,
          access: const CommercialAccess.unprotected(),
        );
        final oldPromotions = DriftPromotionRepository(
          db,
          currencyEpoch: oldEpoch,
          access: const CommercialAccess.unprotected(),
        );
        await repository.apply(await repository.preview(jpy, rate));
        await repository.apply(
          await repository.preview(
            catalog.packs.first,
            CurrencyConversionRate('1'),
          ),
        );
        expect((await stores.load())!.currencyEpoch, isNot(oldEpoch));
        await expectLater(
          commands.create(const ProductInput(name: 'Obsolete', price: '1')),
          throwsA(isA<StateError>()),
        );
        await expectLater(
          oldCustomers.save(CustomerInput(name: 'Obsolete')),
          throwsA(isA<StateError>()),
        );
        expect(await db.select(db.catalogProducts).get(), hasLength(1));
        expect(await db.select(db.customerRecords).get(), isEmpty);
        await expectLater(
          oldDrafts.saveActive(
            SavedDraft(
              id: '89f819be-b15b-4717-b4b3-a09af110feba',
              storeId: storeId,
              title: 'Obsolete',
              status: DraftStatus.active,
              cart: DraftCart(currency: usd),
              createdAtUtcMs: 1000,
              updatedAtUtcMs: 1000,
              rowVersion: 0,
            ),
          ),
          throwsA(isA<StateError>()),
        );
        final promotion = PromotionRule(
          id: '99f819be-b15b-4717-b4b3-a09af110feba',
          name: 'Obsolete',
          scope: PromotionScope.order,
          kind: PromotionKind.fixed,
          value: 100,
          currency: usd,
          minimumSubtotalMinor: 0,
          active: true,
          rowVersion: 1,
        );
        await expectLater(
          oldPromotions.create(
            promotion,
            deviceId: deviceId,
            timestampUtcMs: 1000,
          ),
          throwsA(isA<StateError>()),
        );
        expect(await db.select(db.savedDraftRecords).get(), isEmpty);
        expect(await db.select(db.discountRules).get(), hasLength(1));
      },
    );

    test(
      'blocked amounts report exact count and bounded record examples',
      () async {
        await db
            .update(db.catalogProducts)
            .write(const CatalogProductsCompanion(priceMinor: Value(1)));
        await db.batch((batch) {
          for (var i = 0; i < 12; i++) {
            batch.insert(
              db.catalogProducts,
              CatalogProductsCompanion.insert(
                id: '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
                name: 'Small $i',
                priceMinor: 1,
                currencyCode: 'USD',
                currencyFractionDigits: 2,
                deviceId: deviceId,
                createdAt: 1000,
                updatedAt: 1000,
                rowVersion: 1,
              ),
            );
          }
        });
        await expectLater(
          repository.preview(jpy, rate),
          throwsA(
            isA<CurrencyChangeException>()
                .having(
                  (e) => e.reason,
                  'reason',
                  CurrencyChangeFailure.zeroPrice,
                )
                .having((e) => e.affectedCount, 'count', 13)
                .having((e) => e.sampleNames, 'examples', hasLength(8)),
          ),
        );
        expect(
          await db.customSelect('SELECT * FROM store_currency_changes').get(),
          isEmpty,
        );
      },
    );

    test('keyset batches convert every product exactly once', () async {
      await db.batch((batch) {
        for (var i = 0; i < 260; i++) {
          batch.insert(
            db.catalogProducts,
            CatalogProductsCompanion.insert(
              id: '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
              name: 'Batch $i',
              priceMinor: 125,
              currencyCode: 'USD',
              currencyFractionDigits: 2,
              deviceId: deviceId,
              createdAt: 1000,
              updatedAt: 1000,
              rowVersion: 1,
            ),
          );
        }
      });
      final preview = await repository.preview(jpy, rate);
      expect(preview.products, 261);
      expect(preview.samples, hasLength(8));
      expect(preview.revision.length, lessThan(200));
      await repository.apply(preview);
      final products = await db.select(db.catalogProducts).get();
      expect(products, hasLength(261));
      expect(products.map((p) => p.priceMinor), everyElement(3));
      expect(products.map((p) => p.rowVersion), everyElement(2));
    });
  });

  test('v16 migration snapshots existing account currency without rewriting entries', () async {
    final directory = await Directory.systemTemp.createTemp('currency_v16_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/store.sqlite');
    final initial = AppDatabase(NativeDatabase(file));
    try {
      await DriftStoreConfigurationRepository(
        initial,
        access: const CommercialAccess.unprotected(),
      ).create(configuration());
      final account = DriftCustomerRepository(
        initial,
        storeId,
        deviceId,
        usd,
        const SystemClock(),
        const UuidV7Generator(),
        access: const CommercialAccess.unprotected(),
      );
      final customer = await account.save(CustomerInput(name: 'Ana'));
      await account.postEntry(customer, AccountEntryKind.debt, Money(100, usd));
    } finally {
      await initial.close();
    }
    final sqlite = sqlite3.open(file.path);
    try {
      removeV17Currency(sqlite);
      sqlite.execute('PRAGMA user_version=16');
    } finally {
      sqlite.close();
    }
    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final row = await reopened
        .customSelect(
          'SELECT currency_code, fraction_digits FROM customer_entry_currencies',
        )
        .getSingle();
    expect(row.read<String>('currency_code'), 'USD');
    expect(row.read<int>('fraction_digits'), 2);
    expect(
      (await reopened.select(reopened.customerAccountEntries).getSingle())
          .amountMinor,
      100,
    );
    expect(
      (await reopened.customSelect('PRAGMA user_version').getSingle())
          .read<int>('user_version'),
      reopened.schemaVersion,
    );
  });

  test(
    'v17 to current schema retains old audit without inventing missing detail',
    () async {
      final directory = await Directory.systemTemp.createTemp('currency_v17_');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/store.sqlite');
      final initial = AppDatabase(NativeDatabase(file));
      try {
        await DriftStoreConfigurationRepository(
          initial,
          access: const CommercialAccess.unprotected(),
        ).create(configuration());
        final changes = DriftStoreCurrencyChangeRepository(
          initial,
          catalog,
          const SystemClock(),
          access: const CommercialAccess.unprotected(),
        );
        await changes.apply(await changes.preview(jpy, rate));
      } finally {
        await initial.close();
      }
      final sqlite = sqlite3.open(file.path);
      try {
        removeV18Currency(sqlite);
        sqlite.execute('PRAGMA user_version=17');
      } finally {
        sqlite.close();
      }
      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final persisted = (await DriftStoreConfigurationRepository(
        reopened,
        access: const CommercialAccess.unprotected(),
      ).load())!;
      expect(persisted.currencyCode, 'JPY');
      expect(persisted.currencyEpoch, 1);
      expect(
        await reopened
            .customSelect('SELECT * FROM store_currency_changes')
            .get(),
        hasLength(1),
      );
      expect(
        await reopened
            .customSelect('SELECT * FROM currency_change_details')
            .get(),
        isEmpty,
      );
      final changes = DriftStoreCurrencyChangeRepository(
        reopened,
        catalog,
        const SystemClock(),
        access: const CommercialAccess.unprotected(),
      );
      await changes.apply(
        await changes.preview(kwd, CurrencyConversionRate('1', nominal: true)),
      );
      expect(
        await reopened
            .customSelect('SELECT * FROM store_currency_changes')
            .get(),
        hasLength(2),
      );
      expect(
        (await reopened
                .customSelect('SELECT * FROM currency_change_details')
                .getSingle())
            .read<int>('change_id'),
        2,
      );
      expect(
        (await reopened.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        reopened.schemaVersion,
      );
    },
  );
}
