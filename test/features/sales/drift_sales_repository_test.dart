import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/promotions/data/drift_promotion_repository.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/sales/data/drift_draft_repository.dart';
import 'package:mikiosk/features/sales/data/drift_sales_repository.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/price_calculation.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/domain/sale_quote.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/taxes/data/drift_tax_repository.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:sqlite3/sqlite3.dart';

final class _FixedClock implements Clock {
  const _FixedClock();
  @override
  DateTime nowUtc() => DateTime.fromMillisecondsSinceEpoch(2000, isUtc: true);
}

void main() {
  const storeId = '59f819be-b15b-4717-b4b3-a09af110feba';
  const deviceId = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  const productId = '69f819be-b15b-4717-b4b3-a09af110feba';
  final currency = Currency('USD', 2);
  final pack = CountryPack(
    id: 'generic',
    version: 1,
    locale: 'en',
    currency: currency,
    cashRoundingMinorUnits: 1,
    fiscalMode: 'non_fiscal',
  );
  final product = CatalogItem(
    id: productId,
    name: 'Coffee',
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
    unit: QuantityUnit.kilogram,
    price: Money(1000, currency),
  );
  late Directory directory;
  late File file;
  late AppDatabase db;
  late DriftSalesRepository sales;
  late DriftDraftRepository drafts;

  void open() {
    db = AppDatabase(NativeDatabase(file));
    drafts = DriftDraftRepository(db);
    sales = DriftSalesRepository(
      database: db,
      pack: pack,
      stores: DriftStoreConfigurationRepository(db),
      readPromotions: DriftPromotionRepository(db).readRules,
      readTaxes: DriftTaxRepository(db).readRules,
      clock: const _FixedClock(),
      ids: const UuidV7Generator(),
    );
  }

  Future<SavedDraft> makeDraft() => drafts.saveActive(
    SavedDraft(
      id: const UuidV7Generator().next(),
      storeId: storeId,
      title: 'Draft',
      status: DraftStatus.active,
      cart: DraftCart(currency: currency)
          .add(product)
          .withQuantity(productId, 375),
      createdAtUtcMs: 1000,
      updatedAtUtcMs: 1000,
      rowVersion: 0,
    ),
  );

  List<PaymentInput> cash(SaleQuote quote) => [
    PaymentInput(
      kind: PaymentKind.cash,
      applied: quote.header.total,
      received: Money(1000, currency),
    ),
  ];

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('mikiosk_sales_');
    file = File('${directory.path}/store.sqlite');
    open();
    await DriftStoreConfigurationRepository(db).create(
      StoreConfiguration(
        id: storeId,
        businessName: 'Shop',
        countryPackId: pack.id,
        countryPackVersion: pack.version,
        currencyCode: currency.code,
        locale: pack.locale,
        deviceId: deviceId,
        createdAtUtcMs: 1000,
        updatedAtUtcMs: 1000,
        rowVersion: 1,
      ),
    );
    await db
        .into(db.catalogProducts)
        .insert(
          CatalogProductsCompanion.insert(
            id: productId,
            name: product.name,
            priceMinor: product.price.minorUnits,
            currencyCode: currency.code,
            currencyFractionDigits: currency.fractionDigits,
            unitCode: Value(product.unit.code),
            deviceId: deviceId,
            createdAt: 1000,
            updatedAt: 1000,
            rowVersion: 1,
          ),
        );
  });
  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('sale snapshots and change survive restart and replay', () async {
    await makeDraft();
    await DriftTaxRepository(db).create(
      TaxRule(
        id: const UuidV7Generator().next(),
        name: 'Tax',
        scope: TaxScope.order,
        mode: TaxMode.added,
        rateBasisPoints: 2000,
        active: true,
        rowVersion: 1,
      ),
      deviceId: deviceId,
      timestampUtcMs: 1000,
    );
    final quote = await sales.prepare(storeId);
    expect(quote.header.total.minorUnits, 450);
    expect(quote.lines.single.tax.minorUnits, 75);
    final first = await sales.finalize(quote, cash(quote));
    expect(first.payments.single.change.minorUnits, 550);
    expect(await drafts.loadActive(storeId, currency), isNull);
    await db.close();
    open();
    await (db.update(
      db.catalogProducts,
    )..where((row) => row.id.equals(productId))).write(
      const CatalogProductsCompanion(
        name: Value('Renamed'),
        priceMinor: Value(3000),
      ),
    );
    final recorded = (await sales.find(storeId, first.id))!;
    expect(recorded.quote.matches(quote), isTrue);
    expect(recorded.quote.lines.single.name, 'Coffee');
    expect(recorded.quote.lines.single.quantity, 375);
    expect((await sales.finalize(quote, cash(quote))).id, first.id);
    expect(
      (await sales.findByDraft(storeId, quote.header.draftId))!.id,
      first.id,
    );
    await expectLater(
      sales.finalize(quote, [
        PaymentInput(kind: PaymentKind.debitCard, applied: quote.header.total),
      ]),
      throwsA(isA<CheckoutException>()),
    );
    expect(await sales.history(storeId), hasLength(1));
    expect(await sales.find('another-store', first.id), isNull);
  });

  test('stale draft or tax quote cannot consume the active draft', () async {
    final draft = await makeDraft();
    final quote = await sales.prepare(storeId);
    await drafts.saveActive(
      SavedDraft(
        id: draft.id,
        storeId: storeId,
        title: draft.title,
        status: DraftStatus.active,
        cart: draft.cart.withQuantity(productId, 500),
        createdAtUtcMs: 1000,
        updatedAtUtcMs: 2000,
        rowVersion: draft.rowVersion,
      ),
    );
    await expectLater(
      sales.finalize(quote, cash(quote)),
      throwsA(isA<CheckoutException>()),
    );
    final updated = await sales.prepare(storeId);
    await DriftTaxRepository(db).create(
      TaxRule(
        id: const UuidV7Generator().next(),
        name: 'Tax',
        scope: TaxScope.order,
        mode: TaxMode.added,
        rateBasisPoints: 1000,
        active: true,
        rowVersion: 1,
      ),
      deviceId: deviceId,
      timestampUtcMs: 1000,
    );
    await expectLater(
      sales.finalize(updated, cash(updated)),
      throwsA(isA<CheckoutException>()),
    );
    expect(
      (await drafts.loadActive(
        storeId,
        currency,
      ))!.cart.lines[productId]!.quantity,
      500,
    );
    expect(await sales.history(storeId), isEmpty);
  });

  test('included tax, manual discount and mixed tender reconcile', () async {
    final draft = await makeDraft();
    await drafts.saveActive(
      SavedDraft(
        id: draft.id,
        storeId: storeId,
        title: draft.title,
        status: DraftStatus.active,
        cart: draft.cart.withOrderDiscount(DiscountRate(2000)),
        createdAtUtcMs: 1000,
        updatedAtUtcMs: 2000,
        rowVersion: draft.rowVersion,
      ),
    );
    await DriftTaxRepository(db).create(
      TaxRule(
        id: const UuidV7Generator().next(),
        name: 'Included tax',
        scope: TaxScope.order,
        mode: TaxMode.included,
        rateBasisPoints: 2000,
        active: true,
        rowVersion: 1,
      ),
      deviceId: deviceId,
      timestampUtcMs: 1000,
    );
    final quote = await sales.prepare(storeId);
    expect(quote.header.orderDiscount.minorUnits, 75);
    expect(quote.header.includedTax.minorUnits, 50);
    expect(quote.header.addedTax.minorUnits, 0);
    expect(quote.header.total.minorUnits, 300);
    final sale = await sales.finalize(quote, [
      PaymentInput(
        kind: PaymentKind.cash,
        applied: Money(100, currency),
        received: Money(200, currency),
      ),
      PaymentInput(
        kind: PaymentKind.digitalWallet,
        applied: Money(200, currency),
      ),
    ]);
    expect(sale.payments.first.change.minorUnits, 100);
    expect((await sales.find(storeId, sale.id))!.payments, sale.payments);
  });

  test('disabled product cannot be finalized', () async {
    await makeDraft();
    final quote = await sales.prepare(storeId);
    await (db.update(db.catalogProducts)
          ..where((row) => row.id.equals(productId)))
        .write(const CatalogProductsCompanion(isActive: Value(false)));
    await expectLater(
      sales.finalize(quote, cash(quote)),
      throwsA(isA<CheckoutException>()),
    );
    expect(await drafts.loadActive(storeId, currency), isNotNull);
    expect(await sales.history(storeId), isEmpty);
  });

  test('database failure rolls back sale and retains active draft', () async {
    final draft = await makeDraft();
    final quote = await sales.prepare(storeId);
    await db.customStatement(
      '''CREATE TRIGGER reject_payment BEFORE INSERT ON sale_payment_records
      BEGIN SELECT RAISE(ABORT, 'test failure'); END''',
    );
    await expectLater(
      sales.finalize(quote, cash(quote)),
      throwsA(isA<Exception>()),
    );
    expect(await sales.history(storeId), isEmpty);
    expect(await db.select(db.saleLineRecords).get(), isEmpty);
    expect((await drafts.loadActive(storeId, currency))!.id, draft.id);
    await db.customStatement('DROP TRIGGER reject_payment');
    expect(
      (await sales.finalize(quote, cash(quote))).quote.matches(quote),
      isTrue,
    );
  });

  test('history cursor is stable for equal timestamps', () async {
    for (var i = 0; i < 3; i++) {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      await sales.finalize(quote, cash(quote));
    }
    final first = await sales.history(storeId, limit: 2);
    final next = await sales.history(
      storeId,
      limit: 2,
      before: (
        finalizedAtUtcMs: first.last.finalizedAtUtcMs,
        id: first.last.id,
      ),
    );
    expect(next, hasLength(1));
    expect(first.map((row) => row.id), isNot(contains(next.single.id)));
    expect(await sales.history('another-store'), isEmpty);
  });

  test('v6 upgrade retains products and active drafts', () async {
    final draft = await makeDraft();
    await db.close();
    final old = sqlite3.open(file.path);
    try {
      old.execute('DROP TABLE sale_payment_records');
      old.execute('DROP TABLE sale_line_records');
      old.execute('DROP TABLE sale_records');
      old.execute('PRAGMA user_version = 6');
    } finally {
      old.close();
      open();
    }
    expect((await drafts.loadActive(storeId, currency))!.id, draft.id);
    expect((await sales.prepare(storeId)).lines.single.name, product.name);
    expect(await sales.history(storeId), isEmpty);
    expect(db.schemaVersion, 7);
  });
}
