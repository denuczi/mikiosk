import 'dart:convert';
import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mikiosk/app/documents/receipt_ledger_source.dart';
import 'package:mikiosk/core/presentation/money_display.dart';
import 'package:mikiosk/features/settings/data/drift_store_profile_repository.dart';
import 'package:mikiosk/l10n/generated/app_localizations_en.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/cash/data/drift_cash_repository.dart';
import 'package:mikiosk/features/cash/domain/cash_session.dart';
import 'package:mikiosk/features/customers/data/drift_customer_repository.dart';
import 'package:mikiosk/features/customers/domain/customer.dart';
import 'package:mikiosk/features/inventory/data/drift_inventory_history_repository.dart';
import 'package:mikiosk/features/inventory/domain/inventory_history.dart';
import 'package:mikiosk/features/promotions/data/drift_promotion_repository.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';
import 'package:mikiosk/features/settings/data/drift_store_currency_change_repository.dart';
import 'package:mikiosk/features/settings/domain/store_currency_change.dart';
import 'package:mikiosk/features/sales/data/drift_draft_repository.dart';
import 'package:mikiosk/features/sales/data/drift_sales_repository.dart';
import 'package:mikiosk/features/sales/data/drift_sale_return_repository.dart';
import 'package:mikiosk/features/sales/domain/sale_return.dart';
import 'package:mikiosk/features/sales/domain/sale_discount_approval.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/price_calculation.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/domain/sale_quote.dart';
import 'package:mikiosk/features/sales/domain/sale_profitability.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/taxes/data/drift_tax_repository.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/customer_credit_migration_fixture.dart';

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
    drafts = DriftDraftRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    sales = DriftSalesRepository(
      database: db,
      pack: pack,
      stores: DriftStoreConfigurationRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ),
      readPromotions: DriftPromotionRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).readRules,
      readTaxes: DriftTaxRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).readRules,
      clock: const _FixedClock(),
      ids: const UuidV7Generator(),
      access: const CommercialAccess.unprotected(),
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
    await DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).create(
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
            stockSteps: const Value(10000),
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

  Future<({int stock, int reserved})> balance() async {
    final row = await db.select(db.catalogProducts).getSingle();
    return (stock: row.stockSteps, reserved: row.reservedSteps);
  }

  Future<DriftCashRepository> register() async => DriftCashRepository(
    db,
    (await DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).load())!,
    currency,
    const _FixedClock(),
    access: const CommercialAccess.unprotected(),
  );

  Future<DriftSaleReturnRepository> returns() async =>
      DriftSaleReturnRepository(
        db,
        sales,
        (await DriftStoreConfigurationRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).load())!,
        const _FixedClock(),
        const UuidV7Generator(),
        access: const CommercialAccess.unprotected(),
      );

  const ownerProfile = OperatorProfile(
    id: 'owner',
    name: 'Owner',
    role: OperatorRole.owner,
    active: true,
  );
  final cashierAccess = CommercialAccess.session(
    const OperatorProfile(
      id: 'cashier',
      name: 'Cashier',
      role: OperatorRole.cashier,
      active: true,
    ),
    () => true,
    verifyOwner: (_) async => ownerProfile,
  );

  DriftSalesRepository cashierSales() => DriftSalesRepository(
    database: db,
    pack: pack,
    stores: DriftStoreConfigurationRepository(db, access: cashierAccess),
    readPromotions: DriftPromotionRepository(
      db,
      access: cashierAccess,
    ).readRules,
    readTaxes: DriftTaxRepository(db, access: cashierAccess).readRules,
    clock: const _FixedClock(),
    ids: const UuidV7Generator(),
    access: cashierAccess,
  );

  test(
    'cashier sells and recovers checkout without seeing historical cost',
    () async {
      await makeDraft();
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(costMinor: Value(601)));
      final catalog = DriftCatalogRepository(
        db,
        const UuidV7Generator(),
        access: cashierAccess,
      );
      expect((await catalog.findSellableById(productId))!.cost, isNull);
      await expectLater(
        catalog.costHistory(productId),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final restricted = cashierSales();
      final quote = await restricted.prepare(storeId);
      expect(quote.lines.single.unitCost, isNull);
      final attempt = await restricted.begin(quote, cash(quote));
      expect(
        (await restricted.pending(storeId))!.quote.lines.single.unitCost,
        isNull,
      );
      await restricted.confirmPayment(storeId, attempt.id, 0);
      final sale = await restricted.complete(storeId, attempt.id);
      expect(sale.quote.lines.single.unitCost, isNull);
      expect(sale.recordedBy, 'Cashier');
      expect(
        (await sales.find(
          storeId,
          sale.id,
        ))!.quote.lines.single.unitCost?.minorUnits,
        601,
      );
      expect((await restricted.complete(storeId, attempt.id)).id, sale.id);
      final audit = await db
          .customSelect(
            'SELECT event_kind,operator_name FROM commercial_audit_events ORDER BY event_kind',
          )
          .get();
      expect(audit.map((r) => r.read<String>('event_kind')), [
        'checkout_started',
        'payment_confirmed',
        'sale_completed',
      ]);
      expect(
        audit.every((r) => r.read<String>('operator_name') == 'Cashier'),
        isTrue,
      );
      expect(await balance(), (stock: 9625, reserved: 0));
    },
  );

  test('cashier cannot forge a captured selling price', () async {
    final draft = await makeDraft();
    final restricted = DriftDraftRepository(db, access: cashierAccess);
    SavedDraft edit(DraftCart cart) => SavedDraft(
      id: draft.id,
      storeId: storeId,
      title: draft.title,
      status: DraftStatus.active,
      cart: cart,
      createdAtUtcMs: draft.createdAtUtcMs,
      updatedAtUtcMs: 2000,
      rowVersion: draft.rowVersion,
    );
    final line = draft.cart.lines[productId]!;
    final forged = DraftCart(
      currency: currency,
      lines: {
        productId: line.copyWith(
          quantity: line.quantity,
          unitPrice: Money(1, currency),
        ),
      },
    );
    await expectLater(
      restricted.saveActive(edit(forged)),
      throwsA(isA<DraftStorageException>()),
    );
    final saved = await restricted.saveActive(
      edit(draft.cart.withQuantity(productId, 500)),
    );
    expect(saved.cart.lines[productId]!.quantity, 500);
    expect(saved.cart.lines[productId]!.unitPrice, product.price);
  });

  test(
    'discount proposal cannot reserve or sell without exact owner approval',
    () async {
      final draft = await makeDraft();
      final restrictedDrafts = DriftDraftRepository(db, access: cashierAccess);
      await restrictedDrafts.saveActive(
        SavedDraft(
          id: draft.id,
          storeId: storeId,
          title: draft.title,
          status: DraftStatus.active,
          cart: draft.cart.withOrderDiscount(DiscountRate(1000)),
          createdAtUtcMs: draft.createdAtUtcMs,
          updatedAtUtcMs: 2000,
          rowVersion: draft.rowVersion,
        ),
      );
      final restricted = cashierSales();
      final quote = await restricted.prepare(storeId);
      expect(quote.hasManualDiscounts, isTrue);
      final inputs = cash(quote);
      await expectLater(
        restricted.begin(quote, inputs),
        throwsA(isA<CommercialAccessDenied>()),
      );
      await expectLater(
        restricted.finalize(quote, inputs),
        throwsA(isA<CommercialAccessDenied>()),
      );
      expect(await restricted.pending(storeId), isNull);
      expect((await balance()).reserved, 0);
      final settled = PaymentEngine.settle(quote.header.total, inputs);
      final wrong = await cashierAccess.approve(
        saleDiscountApproval(quote, settled, creditMinor: 1),
        'test',
      );
      await expectLater(
        restricted.begin(quote, inputs, approval: wrong),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final approval = await cashierAccess.approve(
        saleDiscountApproval(quote, settled, creditMinor: 0),
        'test',
      );
      final attempt = await restricted.begin(quote, inputs, approval: approval);
      final replay = await restricted.begin(quote, inputs);
      expect(replay.id, attempt.id);
      await restricted.confirmPayment(storeId, attempt.id, 0);
      await restricted.complete(storeId, attempt.id);
      final audit = await db
          .customSelect(
            "SELECT operator_name,approver_name FROM commercial_audit_events WHERE event_kind='checkout_started' AND resource_id=?",
            variables: [Variable.withString(attempt.id)],
          )
          .getSingle();
      expect(audit.read<String>('operator_name'), 'Cashier');
      expect(audit.read<String>('approver_name'), 'Owner');
    },
  );

  test('cashier can resume a previously prepared refund but cannot start one without approval', () async {
    final drawer = await register();
    await drawer.open(Money(1000, currency));
    await makeDraft();
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(601)));
    final quote = await sales.prepare(storeId);
    final sale = await sales.finalize(quote, cash(quote));
    final owner = await returns();
    const selections = [(position: 0, quantity: 125, restock: true)];
    final restricted = DriftSaleReturnRepository(
      db,
      cashierSales(),
      (await DriftStoreConfigurationRepository(
        db,
        access: cashierAccess,
      ).load())!,
      const _FixedClock(),
      const UuidV7Generator(),
      access: cashierAccess,
    );
    final preview = await restricted.preview(
      sale.id,
      SaleReturnKind.refund,
      selections,
    );
    expect(preview.lines.single.recoveredCostMinor, isNull);
    final id = owner.newId();
    await expectLater(
      restricted.prepare(preview, id, 'Test'),
      throwsA(isA<CommercialAccessDenied>()),
    );
    final plan = await owner.preview(
      sale.id,
      SaleReturnKind.refund,
      selections,
    );
    await owner.prepare(plan, id, 'Test');
    final pending = (await restricted.pending(sale.id))!;
    expect(pending.plan.lines.single.recoveredCostMinor, isNull);
    await restricted.commit(pending.plan, id, 'Test', confirmed: true);
    expect(await balance(), (stock: 9750, reserved: 0));
  });

  test(
    'approved refund survives retry and preserves owner attribution',
    () async {
      final drawer = await register();
      await drawer.open(Money(1000, currency));
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final sale = await sales.finalize(quote, cash(quote));
      final restricted = DriftSaleReturnRepository(
        db,
        cashierSales(),
        (await DriftStoreConfigurationRepository(
          db,
          access: cashierAccess,
        ).load())!,
        const _FixedClock(),
        const UuidV7Generator(),
        access: cashierAccess,
      );
      final plan = await restricted.preview(sale.id, SaleReturnKind.refund, [
        (position: 0, quantity: 125, restock: true),
      ]);
      final id = restricted.newId();
      final approval = await cashierAccess.approve(
        saleReturnApproval(plan, id, 'Approved'),
        'test',
      );
      await expectLater(
        restricted.prepare(plan, id, 'Changed reason', approval: approval),
        throwsA(isA<CommercialAccessDenied>()),
      );
      await restricted.prepare(plan, id, 'Approved', approval: approval);
      final pending = await restricted.prepare(plan, id, 'Approved');
      await restricted.commit(pending.plan, id, 'Approved', confirmed: true);
      await restricted.commit(pending.plan, id, 'Approved', confirmed: true);
      final rows = await db
          .customSelect(
            'SELECT event_kind,operator_name,approver_name FROM commercial_audit_events WHERE resource_id=? ORDER BY event_kind',
            variables: [Variable.withString(id)],
          )
          .get();
      expect(rows.map((r) => r.read<String>('event_kind')), [
        'return_completed',
        'return_confirmed',
        'return_prepared',
      ]);
      expect(rows.last.read<String>('approver_name'), 'Owner');
      expect(await balance(), (stock: 9750, reserved: 0));
    },
  );

  test(
    'cash movement and its audit commit together; an audit failure rolls back',
    () async {
      final store = (await DriftStoreConfigurationRepository(
        db,
        access: cashierAccess,
      ).load())!;
      final drawer = DriftCashRepository(
        db,
        store,
        currency,
        const _FixedClock(),
        access: cashierAccess,
      );
      await drawer.open(Money(1000, currency));
      final session = (await drawer.current())!;
      final amount = Money(100, currency);
      await expectLater(
        drawer.move(session, CashMovementKind.withdrawal, amount, 'Test'),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final request = cashMovementApproval(
        session,
        CashMovementKind.withdrawal,
        amount,
        'Test',
      );
      final first = await cashierAccess.approve(request, 'test');
      await db.customStatement(
        "CREATE TRIGGER fail_audit BEFORE INSERT ON commercial_audit_events WHEN NEW.event_kind='cash_movement' BEGIN SELECT RAISE(ABORT,'test'); END",
      );
      await expectLater(
        drawer.move(
          session,
          CashMovementKind.withdrawal,
          amount,
          'Test',
          approval: first,
        ),
        throwsA(anything),
      );
      expect((await drawer.current())!.withdrawals.minorUnits, 0);
      await db.customStatement('DROP TRIGGER fail_audit');
      await expectLater(
        drawer.move(
          session,
          CashMovementKind.withdrawal,
          amount,
          'Test',
          approval: first,
        ),
        throwsA(isA<CommercialAccessDenied>()),
      );
      final second = await cashierAccess.approve(request, 'test');
      await drawer.move(
        session,
        CashMovementKind.withdrawal,
        amount,
        'Test',
        approval: second,
      );
      expect((await drawer.current())!.withdrawals.minorUnits, 100);
      final row = await db
          .customSelect(
            "SELECT approver_name FROM commercial_audit_events WHERE event_kind='cash_movement'",
          )
          .getSingle();
      expect(row.read<String>('approver_name'), 'Owner');
    },
  );

  test(
    'multi-line refund tokens preserve historical costs and all selections',
    () async {
      const secondId = '79f819be-b15b-4717-b4b3-a09af110feba';
      final second = CatalogItem(
        id: secondId,
        name: 'Tea',
        price: product.price,
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: 1,
        unit: product.unit,
      );
      await db
          .into(db.catalogProducts)
          .insert(
            CatalogProductsCompanion.insert(
              id: secondId,
              name: second.name,
              priceMinor: second.price.minorUnits,
              costMinor: const Value(800),
              currencyCode: currency.code,
              currencyFractionDigits: currency.fractionDigits,
              unitCode: Value(second.unit.code),
              stockSteps: const Value(10000),
              deviceId: deviceId,
              createdAt: 1000,
              updatedAt: 1000,
              rowVersion: 1,
            ),
          );
      await (db.update(db.catalogProducts)
            ..where((p) => p.id.equals(productId)))
          .write(const CatalogProductsCompanion(costMinor: Value(601)));
      final drawer = await register();
      await drawer.open(Money(1000, currency));
      await drafts.saveActive(
        SavedDraft(
          id: const UuidV7Generator().next(),
          storeId: storeId,
          title: 'Draft',
          status: DraftStatus.active,
          cart: DraftCart(currency: currency)
              .add(product)
              .add(second)
              .withQuantity(productId, 375)
              .withQuantity(secondId, 375),
          createdAtUtcMs: 1000,
          updatedAtUtcMs: 1000,
          rowVersion: 0,
        ),
      );
      final quote = await sales.prepare(storeId);
      final sale = await sales.finalize(quote, cash(quote));
      final owner = await returns();
      const selections = [
        (position: 0, quantity: 125, restock: true),
        (position: 1, quantity: 125, restock: true),
      ];
      final plan = await owner.preview(
        sale.id,
        SaleReturnKind.refund,
        selections,
      );
      expect(
        plan.lines.map((l) => l.recoveredCostMinor),
        unorderedEquals([75, 100]),
      );
      final different = await owner.preview(sale.id, SaleReturnKind.refund, [
        selections.first,
        (position: 1, quantity: 125, restock: false),
      ]);
      expect(different.total, plan.total);
      expect(different.signature, isNot(plan.signature));
      final id = owner.newId();
      await owner.prepare(plan, id, 'Multi-line refund');
      final restricted = DriftSaleReturnRepository(
        db,
        cashierSales(),
        (await DriftStoreConfigurationRepository(
          db,
          access: cashierAccess,
        ).load())!,
        const _FixedClock(),
        const UuidV7Generator(),
        access: cashierAccess,
      );
      final pending = (await restricted.pending(sale.id))!;
      expect(pending.plan.signature, plan.signature);
      expect(pending.plan.lines.map((l) => l.recoveredCostMinor), [null, null]);
      await restricted.commit(
        pending.plan,
        id,
        pending.reason,
        confirmed: true,
      );
      await restricted.commit(
        pending.plan,
        id,
        pending.reason,
        confirmed: true,
      );
      final stored = await db
          .customSelect(
            'SELECT recovered_cost_minor FROM sale_return_lines WHERE return_id=?',
            variables: [Variable.withString(id)],
          )
          .get();
      expect(
        stored.map((r) => r.read<int>('recovered_cost_minor')),
        unorderedEquals([75, 100]),
      );
      expect((await owner.load(sale.id)).refundedMinor, 250);
    },
  );

  test(
    'partial returns preserve original sale and split tender, stock and cash',
    () async {
      final drawer = await register();
      await drawer.open(Money(1000, currency));
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final sale = await sales.finalize(quote, [
        PaymentInput(
          kind: PaymentKind.cash,
          applied: Money(200, currency),
          received: Money(500, currency),
        ),
        PaymentInput(
          kind: PaymentKind.debitCard,
          applied: Money(175, currency),
        ),
      ]);
      final repo = await returns();
      final first = await repo.preview(sale.id, SaleReturnKind.refund, [
        (position: 0, quantity: 125, restock: true),
      ]);
      expect(first.total, Money(125, currency));
      expect(first.tenders.single.kind, PaymentKind.cash);
      final id = repo.newId();
      await repo.prepare(first, id, 'Returned item');
      expect(await repo.pendingSaleId(), sale.id);
      await repo.commit(first, id, 'Returned item', confirmed: true);
      await repo.commit(first, id, 'Returned item', confirmed: true);
      expect(await repo.pendingSaleId(), isNull);
      expect((await balance()).stock, 9750);
      expect((await drawer.current())!.expected, Money(1075, currency));
      final second = await repo.preview(sale.id, SaleReturnKind.refund, [
        (position: 0, quantity: 250, restock: false),
      ]);
      expect(second.tenders.map((t) => t.minor), [75, 175]);
      final secondId = repo.newId();
      await repo.prepare(second, secondId, 'Damaged return');
      await repo.commit(second, secondId, 'Damaged return', confirmed: true);
      await initializeDateFormatting('en');
      final profile = await DriftStoreProfileRepository(
        db,
        const _FixedClock(),
        access: const CommercialAccess.unprotected(),
      ).load();
      final receipt = await returnReceipt(
        db: db,
        profile: profile,
        saleId: sale.id,
        returnId: secondId,
        l10n: AppLocalizationsEn(),
        money: MoneyDisplay.forLocale('en'),
        locale: 'en',
      );
      expect(
        receipt.blocks.where((b) => b.amount != null).map((b) => b.amount),
        containsAll(['USD 2.50', 'USD 0.75', 'USD 1.75']),
      );
      expect(receipt.blocks.any((b) => b.text.contains('Coffee')), isTrue);
      await expectLater(
        returnReceipt(
          db: db,
          profile: profile,
          saleId: 'wrong-sale',
          returnId: secondId,
          l10n: AppLocalizationsEn(),
          money: MoneyDisplay.forLocale('en'),
          locale: 'en',
        ),
        throwsStateError,
      );
      expect((await repo.load(sale.id)).complete, isTrue);
      expect((await repo.load(sale.id)).refundedMinor, 375);
      expect((await balance()).stock, 9750);
      expect((await drawer.current())!.expected, Money(1000, currency));
      expect(
        (await sales.find(storeId, sale.id))!.quote.matches(quote),
        isTrue,
      );
      final row = (await sales.history(storeId)).single;
      expect(row.fullyReturned, isTrue);
      expect(row.refunded, Money(375, currency));
      expect(
        (await DriftInventoryHistoryRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).history(kind: InventoryMovementKind.saleReturn)).single.saleId,
        sale.id,
      );
      expect(
        (await drawer.movements((await drawer.current())!))
            .every((m) => m.saleReturnId != null),
        isTrue,
      );
      await expectLater(
        repo.preview(sale.id, SaleReturnKind.refund, [
          (position: 0, quantity: 1, restock: false),
        ]),
        throwsA(isA<SaleReturnException>()),
      );
    },
  );

  test('prepared cancellation survives restart and a failed finalization without double payout', () async {
    final drawer = await register();
    await drawer.open(Money(1000, currency));
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final sale = await sales.finalize(quote, cash(quote));
    final repo = await returns();
    final plan = await repo.preview(sale.id, SaleReturnKind.cancellation, [
      (position: 0, quantity: 375, restock: true),
    ]);
    final id = repo.newId();
    await repo.prepare(plan, id, 'Incorrect sale');
    await expectLater(
      drawer.close((await drawer.current())!, Money(1375, currency), ''),
      throwsA(isA<CashException>()),
    );
    await expectLater(
      sales.prepare(storeId),
      throwsA(
        isA<CheckoutException>().having(
          (e) => e.reason,
          'reason',
          CheckoutFailure.pendingReturn,
        ),
      ),
    );
    await db.close();
    open();
    final recovered = await returns();
    final pending = (await recovered.pending(sale.id))!;
    expect(pending.id, id);
    expect(pending.confirmed, isFalse);
    await db.customStatement(
      "CREATE TRIGGER fail_return BEFORE INSERT ON sale_returns BEGIN SELECT RAISE(ABORT,'test failure'); END",
    );
    await expectLater(
      recovered.commit(pending.plan, id, pending.reason, confirmed: true),
      throwsA(anything),
    );
    expect((await recovered.pending(sale.id))!.confirmed, isTrue);
    expect((await recovered.load(sale.id)).count, 0);
    expect((await balance()).stock, 9625);
    await expectLater(
      recovered.abandon(id, noRefundMade: true),
      throwsA(isA<SaleReturnException>()),
    );
    await db.customStatement('DROP TRIGGER fail_return');
    final retry = (await recovered.pending(sale.id))!;
    await recovered.commit(retry.plan, id, retry.reason, confirmed: true);
    expect((await balance()).stock, 10000);
    expect((await sales.history(storeId)).single.cancelled, isTrue);
    expect(await recovered.pendingSaleId(), isNull);
    expect(
      (await (await register()).current())!.expected,
      Money(1000, currency),
    );
  });

  test('refund of a historical cash sale uses the new session without changing its closed drawer', () async {
    final drawer = await register();
    await drawer.open(Money(1000, currency));
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final sale = await sales.finalize(quote, cash(quote));
    final original = (await drawer.current())!;
    await drawer.close(original, original.expected, '');
    final repo = await returns();
    final selection = [(position: 0, quantity: 375, restock: true)];
    await expectLater(
      repo.preview(sale.id, SaleReturnKind.refund, selection),
      throwsA(
        isA<SaleReturnException>().having(
          (e) => e.reason,
          'reason',
          SaleReturnFailure.cashRequired,
        ),
      ),
    );
    await drawer.open(Money(100, currency));
    await expectLater(
      repo.preview(sale.id, SaleReturnKind.refund, selection),
      throwsA(
        isA<SaleReturnException>().having(
          (e) => e.reason,
          'reason',
          SaleReturnFailure.insufficientCash,
        ),
      ),
    );
    await drawer.move(
      (await drawer.current())!,
      CashMovementKind.deposit,
      Money(400, currency),
      'Initial change',
    );
    final plan = await repo.preview(sale.id, SaleReturnKind.refund, selection);
    final id = repo.newId();
    await repo.prepare(plan, id, 'Returned sale');
    await repo.commit(plan, id, 'Returned sale', confirmed: true);
    final closed = (await drawer.history()).firstWhere(
      (s) => s.id == original.id,
    );
    expect(closed.expected, original.expected);
    expect(closed.counted, original.expected);
    expect((await drawer.current())!.expected, Money(125, currency));
  });

  test('v21 migration adds returns without rewriting historical sales or expense schema', () async {
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final sale = await sales.finalize(quote, cash(quote));
    await db.close();
    final old = sqlite3.open(file.path);
    try {
      removeV22Returns(old);
      old.execute('PRAGMA user_version=21');
    } finally {
      old.close();
      open();
    }
    expect((await (await returns()).load(sale.id)).count, 0);
    expect((await sales.find(storeId, sale.id))!.quote.matches(quote), isTrue);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test(
    'cash register reconciles mixed tender and change exactly once',
    () async {
      final drawer = await register();
      await drawer.open(Money(1000, currency));
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final attempt = await sales.begin(quote, [
        PaymentInput(
          kind: PaymentKind.cash,
          applied: Money(200, currency),
          received: Money(500, currency),
        ),
        PaymentInput(
          kind: PaymentKind.debitCard,
          applied: Money(175, currency),
        ),
      ]);
      final initial = (await drawer.current())!;
      await sales.confirmPayment(storeId, attempt.id, 0);
      expect((await drawer.current())!.cashSales.minorUnits, 0);
      await expectLater(
        drawer.close(initial, Money(1000, currency), ''),
        throwsA(
          isA<CashException>().having(
            (e) => e.reason,
            'reason',
            CashFailure.pendingCheckout,
          ),
        ),
      );
      await sales.confirmPayment(storeId, attempt.id, 1);
      final sale = await sales.complete(storeId, attempt.id);
      expect((await sales.complete(storeId, attempt.id)).id, sale.id);
      final after = (await drawer.current())!;
      expect(after.saleCount, 1);
      expect(after.cashSales.minorUnits, 200);
      expect(after.nonCashSales.minorUnits, 175);
      expect(after.expected.minorUnits, 1200);
      expect(
        (await drawer.paymentBreakdown(after))[PaymentKind.cash]?.minorUnits,
        200,
      );
      expect(
        (await drawer.paymentBreakdown(
          after,
        ))[PaymentKind.debitCard]?.minorUnits,
        175,
      );
      expect((await drawer.sales(after)).single.id, sale.id);
      await expectLater(
        drawer.close(initial, Money(1000, currency), ''),
        throwsA(
          isA<CashException>().having(
            (e) => e.reason,
            'reason',
            CashFailure.stale,
          ),
        ),
      );
      await drawer.move(
        after,
        CashMovementKind.deposit,
        Money(50, currency),
        'Float',
      );
      await drawer.move(
        (await drawer.current())!,
        CashMovementKind.withdrawal,
        Money(100, currency),
        'Safe',
      );
      final ready = (await drawer.current())!;
      expect(ready.expected.minorUnits, 1150);
      await expectLater(
        drawer.close(ready, Money(1140, currency), ''),
        throwsA(
          isA<CashException>().having(
            (e) => e.reason,
            'reason',
            CashFailure.invalidReason,
          ),
        ),
      );
      await drawer.close(ready, Money(1140, currency), 'Counted shortage');
      expect(await drawer.current(), isNull);
      final closed = (await drawer.history()).single;
      expect(closed.difference!.minorUnits, -10);
      expect(await drawer.movements(closed), hasLength(2));
      await makeDraft();
      await expectLater(
        sales.prepare(storeId),
        throwsA(
          isA<CheckoutException>().having(
            (e) => e.reason,
            'reason',
            CheckoutFailure.cashSessionRequired,
          ),
        ),
      );
    },
  );

  test(
    'cash register persists after restart and excludes pre-activation sales',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      await sales.finalize(quote, cash(quote));
      final drawer = await register();
      await drawer.open(Money(500, currency));
      await expectLater(
        drawer.open(Money(0, currency)),
        throwsA(isA<CashException>()),
      );
      final beforeRestart = (await drawer.current())!;
      expect(beforeRestart.saleCount, 0);
      await db.close();
      open();
      final restored = await register();
      final active = (await restored.current())!;
      expect(active.id, beforeRestart.id);
      expect(active.openedAt, beforeRestart.openedAt);
      expect(active.isOpen, isTrue);
      expect(active.counted, isNull);
      expect(active.expected.minorUnits, 500);
      await expectLater(
        restored.move(
          active,
          CashMovementKind.withdrawal,
          Money(501, currency),
          'Safe',
        ),
        throwsA(
          isA<CashException>().having(
            (e) => e.reason,
            'reason',
            CashFailure.insufficientCash,
          ),
        ),
      );
      final packs = CountryPackCatalog(pack);
      final target = packs.packs.firstWhere((p) => p.currency.code == 'JPY');
      final change = DriftStoreCurrencyChangeRepository(
        db,
        packs,
        const _FixedClock(),
        access: const CommercialAccess.unprotected(),
      );
      await expectLater(
        change.preview(target, CurrencyConversionRate('2')),
        throwsA(
          isA<CurrencyChangeException>().having(
            (e) => e.reason,
            'reason',
            CurrencyChangeFailure.openCashSession,
          ),
        ),
      );
      await restored.close(active, Money(500, currency), '');
      await change.apply(
        await change.preview(target, CurrencyConversionRate('2')),
      );
      final historical = (await restored.history()).single;
      expect(historical.currency, currency);
      expect(historical.expected.minorUnits, 500);
    },
  );

  test(
    'opening and closing a register invalidate a currency conversion preview',
    () async {
      final drawer = await register();
      final packs = CountryPackCatalog(pack);
      final target = packs.packs.firstWhere((p) => p.currency.code == 'JPY');
      final change = DriftStoreCurrencyChangeRepository(
        db,
        packs,
        const _FixedClock(),
        access: const CommercialAccess.unprotected(),
      );
      final preview = await change.preview(target, CurrencyConversionRate('2'));
      await drawer.open(Money(0, currency));
      await drawer.close((await drawer.current())!, Money(0, currency), '');
      await expectLater(
        change.apply(preview),
        throwsA(
          isA<CurrencyChangeException>().having(
            (e) => e.reason,
            'reason',
            CurrencyChangeFailure.stale,
          ),
        ),
      );
    },
  );

  test('cash register counts credit separately and refuses overflow before collection', () async {
    final drawer = await register();
    await drawer.open(Money(9223372036854775807, currency));
    await makeDraft();
    final quote = await sales.prepare(storeId);
    await expectLater(
      sales.begin(quote, cash(quote)),
      throwsA(
        isA<CheckoutException>().having(
          (e) => e.reason,
          'reason',
          CheckoutFailure.cashSessionCapacity,
        ),
      ),
    );
    expect(await sales.pending(storeId), isNull);
    await drawer.close(
      (await drawer.current())!,
      Money(9223372036854775807, currency),
      '',
    );
    await drawer.open(Money(1000, currency));
    final customer = await DriftCustomerRepository(
      db,
      storeId,
      deviceId,
      currency,
      const _FixedClock(),
      const UuidV7Generator(),
      access: const CommercialAccess.unprotected(),
    ).save(CustomerInput(name: 'Credit customer'));
    final attempt = await sales.begin(
      quote,
      [],
      customerId: customer.id,
      credit: quote.header.total,
    );
    await sales.complete(storeId, attempt.id);
    final summary = (await drawer.current())!;
    expect(summary.creditSales, quote.header.total);
    expect(summary.cashSales.minorUnits, 0);
    expect(summary.expected.minorUnits, 1000);
  });

  test('cash register rolls back sale link and retains pending checkout on failure', () async {
    final drawer = await register();
    await drawer.open(Money(0, currency));
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final attempt = await sales.begin(quote, cash(quote));
    await sales.confirmPayment(storeId, attempt.id, 0);
    await db.customStatement(
      "CREATE TRIGGER test_cash_fail BEFORE INSERT ON sale_payment_records BEGIN SELECT RAISE(ABORT,'test failure'); END",
    );
    await expectLater(sales.complete(storeId, attempt.id), throwsA(anything));
    expect((await drawer.current())!.saleCount, 0);
    expect((await sales.pending(storeId))!.isFullyConfirmed, isTrue);
    await db.customStatement('DROP TRIGGER test_cash_fail');
    await sales.complete(storeId, attempt.id);
    expect((await drawer.current())!.cashSales, quote.header.total);
  });

  test(
    'v18 migration creates an empty drawer without assigning old sales',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final oldSale = await sales.finalize(quote, cash(quote));
      await db.close();
      final legacy = sqlite3.open(file.path);
      try {
        removeV19Cash(legacy);
        legacy.execute('PRAGMA user_version=18');
      } finally {
        legacy.close();
        open();
      }
      final drawer = await register();
      expect(await drawer.history(), isEmpty);
      expect(await drawer.current(), isNull);
      expect(
        (await sales.find(storeId, oldSale.id))!.quote.matches(quote),
        isTrue,
      );
      await drawer.open(Money(0, currency));
      expect((await drawer.current())!.saleCount, 0);
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        ),
        db.schemaVersion,
      );
    },
  );

  test(
    'currency conversion preserves historical sales and permits new sales',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final oldSale = await sales.finalize(quote, cash(quote));
      final packs = CountryPackCatalog(pack);
      final target = packs.packs.firstWhere((p) => p.currency.code == 'JPY');
      final change = DriftStoreCurrencyChangeRepository(
        db,
        packs,
        const _FixedClock(),
        access: const CommercialAccess.unprotected(),
      );
      await change.apply(
        await change.preview(target, CurrencyConversionRate('2')),
      );
      await expectLater(sales.prepare(storeId), throwsA(isA<StateError>()));
      final currencyEpoch = (await DriftStoreConfigurationRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).load())!.currencyEpoch;
      final updatedSales = DriftSalesRepository(
        database: db,
        currencyEpoch: currencyEpoch,
        pack: target,
        stores: DriftStoreConfigurationRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ),
        readPromotions: DriftPromotionRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).readRules,
        readTaxes: DriftTaxRepository(
          db,
          access: const CommercialAccess.unprotected(),
        ).readRules,
        clock: const _FixedClock(),
        ids: const UuidV7Generator(),
        access: const CommercialAccess.unprotected(),
      );
      expect(
        (await updatedSales.find(storeId, oldSale.id))!.quote.matches(quote),
        isTrue,
      );
      expect(
        (await updatedSales.history(storeId)).single.total.currency,
        currency,
      );
      final converted = await db.select(db.catalogProducts).getSingle();
      final nextProduct = CatalogItem(
        id: productId,
        name: product.name,
        price: Money(converted.priceMinor, target.currency),
        categoryId: null,
        barcode: null,
        isActive: true,
        rowVersion: converted.rowVersion,
        unit: product.unit,
        stockSteps: converted.stockSteps,
      );
      await DriftDraftRepository(
        db,
        currencyEpoch: currencyEpoch,
        access: const CommercialAccess.unprotected(),
      ).saveActive(
        SavedDraft(
          id: const UuidV7Generator().next(),
          storeId: storeId,
          title: 'New draft',
          status: DraftStatus.active,
          cart: DraftCart(currency: target.currency).add(nextProduct),
          createdAtUtcMs: 3000,
          updatedAtUtcMs: 3000,
          rowVersion: 0,
        ),
      );
      final nextQuote = await updatedSales.prepare(storeId);
      await updatedSales.finalize(nextQuote, [
        PaymentInput(
          kind: PaymentKind.cash,
          applied: nextQuote.header.total,
          received: nextQuote.header.total,
        ),
      ]);
      expect(
        (await updatedSales.history(storeId))
            .map((sale) => sale.total.currency.code),
        unorderedEquals(['USD', 'JPY']),
      );
    },
  );

  test(
    'an open checkout with reserved stock blocks currency conversion',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      await sales.begin(quote, cash(quote));
      final packs = CountryPackCatalog(pack);
      final target = packs.packs.firstWhere((p) => p.currency.code == 'JPY');
      final change = DriftStoreCurrencyChangeRepository(
        db,
        packs,
        const _FixedClock(),
        access: const CommercialAccess.unprotected(),
      );
      await expectLater(
        change.preview(target, CurrencyConversionRate('2')),
        throwsA(
          isA<CurrencyChangeException>().having(
            (e) => e.reason,
            'reason',
            CurrencyChangeFailure.pendingCheckout,
          ),
        ),
      );
      expect(await balance(), (stock: 10000, reserved: 375));
    },
  );

  test('insufficient stock is rejected before accepting money', () async {
    await makeDraft();
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(stockSteps: Value(374)));
    await expectLater(
      sales.prepare(storeId),
      throwsA(
        isA<CheckoutException>().having(
          (error) => error.reason,
          'reason',
          CheckoutFailure.insufficientStock,
        ),
      ),
    );
    expect(await balance(), (stock: 374, reserved: 0));
    expect(await sales.pending(storeId), isNull);
    expect(await sales.history(storeId), isEmpty);
  });

  test(
    'an outdated quote cannot reserve stock that was sold or adjusted',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(stockSteps: Value(0)));
      await expectLater(
        sales.begin(quote, cash(quote)),
        throwsA(isA<CheckoutException>()),
      );
      expect(await balance(), (stock: 0, reserved: 0));
      expect(await sales.pending(storeId), isNull);
    },
  );

  test(
    'cost snapshot is frozen before receiving payment and survives restart',
    () async {
      await makeDraft();
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(costMinor: Value(601)));
      final quote = await sales.prepare(storeId);
      expect(quote.lines.single.unitCost?.minorUnits, 601);
      final profit = SaleProfitability.of(quote);
      expect(profit.costOfGoods?.minorUnits, 225); // 0.375 × 601, rounded once.
      expect(profit.grossProfit?.minorUnits, 150);
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(costMinor: Value(800)));
      await expectLater(
        sales.begin(quote, cash(quote)),
        throwsA(isA<CheckoutException>()),
      );
      final current = await sales.prepare(storeId);
      final attempt = await sales.begin(current, cash(current));
      await sales.confirmPayment(storeId, attempt.id, 0);
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(costMinor: Value(900)));
      await db.close();
      open();
      final recorded = await sales.complete(storeId, attempt.id);
      expect(recorded.quote.lines.single.unitCost?.minorUnits, 800);
      expect(SaleProfitability.of(recorded.quote).grossProfit?.minorUnits, 75);
      expect((await sales.complete(storeId, attempt.id)).id, recorded.id);
      expect(
        (await sales.find(storeId, recorded.id))!.quote.matches(current),
        isTrue,
      );
      expect(await balance(), (stock: 9625, reserved: 0));
      await expectLater(
        db.customStatement('UPDATE sale_line_records SET unit_cost_minor = 0'),
        throwsA(isA<Exception>()),
      );
    },
  );

  test('unknown costs are not zero and zero cost is valid', () async {
    await makeDraft();
    final unknown = SaleProfitability.of(await sales.prepare(storeId));
    expect(unknown.missingCostLines, 1);
    expect(unknown.costOfGoods, isNull);
    expect(unknown.grossProfit, isNull);
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(0)));
    final zero = SaleProfitability.of(await sales.prepare(storeId));
    expect(zero.missingCostLines, 0);
    expect(zero.costOfGoods?.minorUnits, 0);
    expect(zero.grossProfit?.minorUnits, 375);
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(2000)));
    expect(
      SaleProfitability.of(await sales.prepare(storeId))
          .grossProfit
          ?.minorUnits,
      -375,
    );
  });

  test(
    'v12 upgrade records an initial price without changing cost or sales',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final original = await sales.finalize(quote, cash(quote));
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(costMinor: Value(250)));
      await db.close();
      final legacy = sqlite3.open(file.path);
      try {
        removeV13Prices(legacy);
        legacy.execute('PRAGMA user_version = 12');
      } finally {
        legacy.close();
        open();
      }
      expect(
        (await sales.find(storeId, original.id))!.quote.lines.single.unitCost,
        isNull,
      );
      final price = await db.select(db.productPriceRecords).getSingle();
      expect(price.priceMinor, 1000);
      expect(price.isBaseline, isTrue);
      expect(
        (await db.select(db.productCostRecords).getSingle()).costMinor,
        250,
      );
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(priceMinor: Value(1100)));
      expect(
        (await db.select(db.productPriceRecords).get()).map(
          (row) => row.priceMinor,
        ),
        unorderedEquals([1000, 1100]),
      );
    },
  );

  test('v11 migration keeps historical and pending costs unknown', () async {
    await makeDraft();
    final first = await sales.prepare(storeId);
    final original = await sales.finalize(first, cash(first));
    await makeDraft();
    final next = await sales.prepare(storeId);
    final attempt = await sales.begin(next, cash(next));
    await sales.confirmPayment(storeId, attempt.id, 0);
    await db.close();
    final legacy = sqlite3.open(file.path);
    try {
      removeV12Costs(legacy);
      final row = legacy.select(
        'SELECT payload FROM checkout_attempt_records WHERE id = ?',
        [attempt.id],
      ).single;
      final payload =
          jsonDecode(row['payload'] as String) as Map<String, Object?>;
      for (final line in payload['lines'] as List<Object?>) {
        (line as Map<String, Object?>).remove('unit_cost_minor');
      }
      legacy.execute(
        'UPDATE checkout_attempt_records SET payload = ? WHERE id = ?',
        [jsonEncode(payload), attempt.id],
      );
      legacy.execute('PRAGMA user_version = 11');
    } finally {
      legacy.close();
      open();
    }
    expect(
      (await sales.find(storeId, original.id))!.quote.lines.single.unitCost,
      isNull,
    );
    expect((await sales.pending(storeId))!.quote.lines.single.unitCost, isNull);
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(500)));
    final recovered = await sales.complete(storeId, attempt.id);
    expect(recovered.quote.lines.single.unitCost, isNull);
    expect(SaleProfitability.of(recovered.quote).grossProfit, isNull);
    expect(await balance(), (stock: 9250, reserved: 0));
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );
  });

  test('inventory records one deduction for a recovered checkout', () async {
    final history = DriftInventoryHistoryRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final attempt = await sales.begin(quote, cash(quote));
    expect(await balance(), (stock: 10000, reserved: 375));
    expect(
      (await history.history()).single.kind,
      InventoryMovementKind.opening,
    );
    await sales.confirmPayment(storeId, attempt.id, 0);
    await db.close();
    open();
    final sale = await sales.complete(storeId, attempt.id);
    expect((await sales.complete(storeId, attempt.id)).id, sale.id);
    final entries = await DriftInventoryHistoryRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).history();
    expect(entries, hasLength(2));
    expect(entries.first.kind, InventoryMovementKind.sale);
    expect(entries.first.saleId, sale.id);
    expect(entries.first.previousSteps, 10000);
    expect(entries.first.resultingSteps, 9625);
    expect(entries.first.deltaSteps, -375);
    expect(entries.first.unit, QuantityUnit.kilogram);
  });

  test('unpaid checkout abandonment does not create a movement', () async {
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final attempt = await sales.begin(quote, cash(quote));
    await sales.abandonUnpaid(storeId, attempt.id);
    expect(await balance(), (stock: 10000, reserved: 0));
    expect(
      await DriftInventoryHistoryRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).history(),
      hasLength(1),
    );
  });

  test(
    'v13 upgrade records observed stock and preserves reservations',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final attempt = await sales.begin(quote, cash(quote));
      await sales.confirmPayment(storeId, attempt.id, 0);
      await db.close();
      final legacy = sqlite3.open(file.path);
      try {
        removeV14Inventory(legacy);
        legacy.execute('PRAGMA user_version = 13');
      } finally {
        legacy.close();
        open();
      }
      final history = DriftInventoryHistoryRepository(
        db,
        access: const CommercialAccess.unprotected(),
      );
      final baseline = (await history.history()).single;
      expect(baseline.kind, InventoryMovementKind.baseline);
      expect(baseline.resultingSteps, 10000);
      expect(await balance(), (stock: 10000, reserved: 375));
      final sale = await sales.complete(storeId, attempt.id);
      final entries = await history.history();
      expect(entries, hasLength(2));
      expect(entries.first.saleId, sale.id);
      expect(entries.first.resultingSteps, 9625);
      expect(await balance(), (stock: 9625, reserved: 0));
    },
  );

  test('sale snapshots and change survive restart and replay', () async {
    await makeDraft();
    await DriftTaxRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).create(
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
    expect(await balance(), (stock: 9625, reserved: 0));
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
    expect(await balance(), (stock: 9625, reserved: 0));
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
    final movements = await DriftInventoryHistoryRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).history();
    expect(movements, hasLength(2));
    expect(movements.first.kind, InventoryMovementKind.sale);
    expect(movements.first.saleId, first.id);
    expect(movements.first.productName, 'Coffee');
    expect(movements.first.deltaSteps, -375);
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
    await DriftTaxRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).create(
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
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(400)));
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
    await DriftTaxRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).create(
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
    final profit = SaleProfitability.of(quote);
    expect(profit.netRevenue.minorUnits, 250);
    expect(profit.costOfGoods?.minorUnits, 150);
    expect(profit.grossProfit?.minorUnits, 100);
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
    expect(await balance(), (stock: 10000, reserved: 0));
    expect(
      await DriftInventoryHistoryRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).history(),
      hasLength(1),
    );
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

  test(
    'history filters by ID, date bounds, and store before pagination',
    () async {
      for (var i = 0; i < 3; i++) {
        await makeDraft();
        final quote = await sales.prepare(storeId);
        await sales.finalize(quote, cash(quote));
      }
      final all = await sales.history(storeId);
      final chosen = all.last;
      final exact = SaleHistoryFilter(idPrefix: ' ${chosen.id.toUpperCase()} ');
      expect(
        (await sales.history(storeId, filter: exact, limit: 1)).single.id,
        chosen.id,
      );
      expect(await sales.history('another-store', filter: exact), isEmpty);
      expect(
        await sales.history(storeId, filter: exact, customerId: 'other'),
        isEmpty,
      );
      expect(
        await sales.history(
          storeId,
          filter: const SaleHistoryFilter(idPrefix: '%'),
        ),
        isEmpty,
      );
      final time = chosen.finalizedAtUtcMs;
      final within = SaleHistoryFilter(fromUtcMs: time, untilUtcMs: time + 1);
      final first = await sales.history(storeId, filter: within, limit: 2);
      final next = await sales.history(
        storeId,
        filter: within,
        limit: 2,
        before: (
          finalizedAtUtcMs: first.last.finalizedAtUtcMs,
          id: first.last.id,
        ),
      );
      expect(first, hasLength(2));
      expect(next.single.id, chosen.id);
      expect(
        await sales.history(
          storeId,
          filter: SaleHistoryFilter(untilUtcMs: time),
        ),
        isEmpty,
      );
      expect(
        await sales.history(
          storeId,
          filter: SaleHistoryFilter(fromUtcMs: time + 1),
        ),
        isEmpty,
      );
      expect(
        await sales.history(
          storeId,
          filter: SaleHistoryFilter(idPrefix: chosen.id.substring(0, 12)),
        ),
        contains(chosen),
      );
    },
  );

  test('checkout plan survives restart and blocks draft edits', () async {
    final draft = await makeDraft();
    final quote = await sales.prepare(storeId);
    final plan = await sales.begin(quote, cash(quote));
    expect((await sales.begin(quote, cash(quote))).id, plan.id);
    expect(await balance(), (stock: 10000, reserved: 375));
    expect(await sales.history(storeId), isEmpty);
    expect(
      (await drafts.loadActive(storeId, currency))!.checkoutLocked,
      isTrue,
    );
    await expectLater(
      drafts.park(draft, 'Blocked', 2000),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      sales.finalize(quote, cash(quote)),
      throwsA(isA<CheckoutException>()),
    );
    await expectLater(
      sales.complete(storeId, plan.id),
      throwsA(isA<CheckoutException>()),
    );
    await db.close();
    open();
    final recovered = (await sales.pending(storeId))!;
    expect(recovered.id, plan.id);
    expect(recovered.quote.matches(quote), isTrue);
    expect(recovered.payments, plan.payments);
    expect(recovered.confirmedCount, 0);
    expect(await balance(), (stock: 10000, reserved: 375));
    expect(await sales.pending('another-store'), isNull);
    await expectLater(
      sales.confirmPayment('another-store', plan.id, 0),
      throwsA(isA<CheckoutException>()),
    );
    final confirmed = await sales.confirmPayment(storeId, plan.id, 0);
    expect(confirmed.isFullyConfirmed, isTrue);
    expect((await sales.confirmPayment(storeId, plan.id, 0)).confirmedCount, 1);
    await expectLater(
      sales.abandonUnpaid(storeId, plan.id),
      throwsA(isA<CheckoutException>()),
    );
    // A later catalog edit cannot change the amount already received.
    await (db.update(
      db.catalogProducts,
    )..where((row) => row.id.equals(productId))).write(
      const CatalogProductsCompanion(
        name: Value('Changed'),
        isActive: Value(false),
      ),
    );
    await db.close();
    open();
    final sale = await sales.complete(storeId, plan.id);
    expect(sale.quote.matches(quote), isTrue);
    expect(sale.payments.single.change.minorUnits, 625);
    expect((await sales.complete(storeId, plan.id)).id, sale.id);
    expect(await balance(), (stock: 9625, reserved: 0));
    expect(await drafts.loadActive(storeId, currency), isNull);
    expect(await sales.pending(storeId), isNull);
    expect(await sales.history(storeId), hasLength(1));
  });

  test('unpaid abandonment unlocks the original draft', () async {
    final draft = await makeDraft();
    final quote = await sales.prepare(storeId);
    final first = await sales.begin(quote, cash(quote));
    await sales.abandonUnpaid(storeId, first.id);
    await sales.abandonUnpaid(storeId, first.id);
    expect(await balance(), (stock: 10000, reserved: 0));
    expect(await sales.pending(storeId), isNull);
    expect(
      (await drafts.loadActive(storeId, currency))!.checkoutLocked,
      isFalse,
    );
    expect(await sales.history(storeId), isEmpty);
    final next = await sales.begin(quote, cash(quote));
    expect(next.id, isNot(first.id));
    await expectLater(
      sales.complete(storeId, first.id),
      throwsA(isA<CheckoutException>()),
    );
    await sales.abandonUnpaid(storeId, next.id);
    final parked = await drafts.park(draft, 'Retained', 2000);
    expect(parked.id, draft.id);
  });

  test('partial confirmation preserves received cash when remaining method changes', () async {
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final plan = await sales.begin(quote, [
      PaymentInput(
        kind: PaymentKind.cash,
        applied: Money(100, currency),
        received: Money(200, currency),
      ),
      PaymentInput(kind: PaymentKind.creditCard, applied: Money(275, currency)),
    ]);
    await expectLater(
      sales.confirmPayment(storeId, plan.id, 1),
      throwsA(isA<CheckoutException>()),
    );
    await sales.confirmPayment(storeId, plan.id, 0);
    await expectLater(
      sales.replaceRemaining(storeId, plan.id, 0, []),
      throwsA(isA<CheckoutException>()),
    );
    final newPayments = [
      PaymentInput(
        kind: PaymentKind.bankTransfer,
        applied: Money(275, currency),
      ),
    ];
    final replacement = await sales.replaceRemaining(
      storeId,
      plan.id,
      1,
      newPayments,
    );
    expect(replacement.replacesId, plan.id);
    expect(replacement.confirmedCount, 1);
    expect(await balance(), (stock: 10000, reserved: 375));
    expect(replacement.payments.first, plan.payments.first);
    expect(
      (await sales.replaceRemaining(storeId, plan.id, 1, newPayments)).id,
      replacement.id,
    );
    expect((await db.select(db.checkoutAttemptRecords).get()), hasLength(2));
    await db.close();
    open();
    expect((await sales.pending(storeId))!.id, replacement.id);
    await sales.confirmPayment(storeId, replacement.id, 1);
    final sale = await sales.complete(storeId, replacement.id);
    expect(sale.payments.first, plan.payments.first);
    expect(sale.payments.last.kind, PaymentKind.bankTransfer);
    expect(await sales.history(storeId), hasLength(1));
  });

  test('failed completion retains confirmed progress and lock', () async {
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final plan = await sales.begin(quote, cash(quote));
    await sales.confirmPayment(storeId, plan.id, 0);
    await db.customStatement(
      "CREATE TRIGGER reject_checkout_payment BEFORE INSERT ON sale_payment_records BEGIN SELECT RAISE(ABORT, 'test failure'); END",
    );
    await expectLater(
      sales.complete(storeId, plan.id),
      throwsA(isA<Exception>()),
    );
    expect(await sales.history(storeId), isEmpty);
    expect((await sales.pending(storeId))!.isFullyConfirmed, isTrue);
    expect(await balance(), (stock: 10000, reserved: 375));
    expect(
      (await drafts.loadActive(storeId, currency))!.checkoutLocked,
      isTrue,
    );
    await db.customStatement('DROP TRIGGER reject_checkout_payment');
    expect((await sales.complete(storeId, plan.id)).id, plan.id);
    expect(await balance(), (stock: 9625, reserved: 0));
    expect(await sales.history(storeId), hasLength(1));
  });

  DriftCustomerRepository customers() => DriftCustomerRepository(
    db,
    storeId,
    deviceId,
    currency,
    const _FixedClock(),
    const UuidV7Generator(),
    access: const CommercialAccess.unprotected(),
  );

  test(
    'partial cash credit survives restart and posts one linked receivable',
    () async {
      final customer = await customers().save(CustomerInput(name: 'Ana'));
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final received = Money(100, currency);
      final credit = quote.header.total - received;
      final attempt = await sales.begin(
        quote,
        [
          PaymentInput(
            kind: PaymentKind.cash,
            applied: received,
            received: received,
          ),
        ],
        customerId: customer.id,
        credit: credit,
      );
      expect(attempt.customer?.credit, credit);
      expect(attempt.payments.single.applied, received);
      expect(
        (await customers().page('', 0)).items.single.balance.minorUnits,
        0,
      );
      await expectLater(
        customers().setArchived(customer, archived: true),
        throwsA(
          isA<CustomerArchiveException>().having(
            (e) => e.reason,
            'reason',
            CustomerArchiveFailure.pendingCheckout,
          ),
        ),
      );
      await db.close();
      open();
      final recovered = (await sales.pending(storeId))!;
      expect(recovered.customer, attempt.customer);
      await sales.confirmPayment(storeId, recovered.id, 0);
      final sale = await sales.complete(storeId, recovered.id);
      expect(sale.customer?.name, 'Ana');
      expect(sale.customer?.credit, credit);
      expect(sale.payments.single.received, received);
      expect((await sales.complete(storeId, recovered.id)).id, sale.id);
      final entries = await customers().history(customer.id, 0);
      expect(entries, hasLength(1));
      expect(entries.single.saleId, sale.id);
      expect(entries.single.amount, credit);
      final current = (await customers().page('', 0)).items.single;
      expect(current.balance, credit);
      final productRow = await db.select(db.catalogProducts).getSingle();
      expect(productRow.stockSteps, 9625);
      expect(productRow.reservedSteps, 0);
      final renamed = await customers().save(
        CustomerInput(name: 'Ana updated'),
        existing: current,
      );
      final paid = await customers().postEntry(
        renamed,
        AccountEntryKind.repayment,
        credit,
      );
      await customers().setArchived(paid, archived: true);
      expect((await sales.find(storeId, sale.id))!.customer?.name, 'Ana');
      expect((await sales.history(storeId)).single.credit, credit);
      expect(
        (await sales.history(storeId, customerId: customer.id)).single.id,
        sale.id,
      );
      expect(
        await sales.history(storeId, customerId: 'another-customer'),
        isEmpty,
      );
      expect(
        await sales.history('another-store', customerId: customer.id),
        isEmpty,
      );
    },
  );

  test('customer purchase history includes fully paid sales without account entries', () async {
    final customer = await customers().save(CustomerInput(name: 'Ana'));
    final other = await customers().save(CustomerInput(name: 'Bob'));
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final attempt = await sales.begin(quote, [
      PaymentInput(kind: PaymentKind.bankTransfer, applied: quote.header.total),
    ], customerId: customer.id);
    await sales.confirmPayment(storeId, attempt.id, 0);
    final sale = await sales.complete(storeId, attempt.id);
    expect(await customers().history(customer.id, 0), isEmpty);
    expect(
      (await sales.history(storeId, customerId: customer.id)).single.id,
      sale.id,
    );
    expect(await sales.history(storeId, customerId: other.id), isEmpty);
  });

  test(
    'full credit has no tender and rolls back debt, stock and sale on failure',
    () async {
      final customer = await customers().save(CustomerInput(name: 'Ana'));
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final plan = await sales.begin(
        quote,
        [],
        customerId: customer.id,
        credit: quote.header.total,
      );
      expect(plan.isFullyConfirmed, isTrue);
      await db.customStatement(
        "CREATE TRIGGER reject_receivable BEFORE INSERT ON customer_account_entries BEGIN SELECT RAISE(ABORT, 'test'); END",
      );
      await expectLater(
        sales.complete(storeId, plan.id),
        throwsA(isA<SqliteException>()),
      );
      expect(await sales.history(storeId), isEmpty);
      expect((await sales.pending(storeId))!.id, plan.id);
      expect(
        (await customers().page('', 0)).items.single.balance.minorUnits,
        0,
      );
      expect(
        (await db.select(db.catalogProducts).getSingle()).reservedSteps,
        375,
      );
      await db.customStatement('DROP TRIGGER reject_receivable');
      final sale = await sales.complete(storeId, plan.id);
      expect(sale.payments, isEmpty);
      expect(sale.customer?.credit, quote.header.total);
      expect(
        (await customers().page('', 0)).items.single.balance,
        quote.header.total,
      );
    },
  );

  test(
    'credit requires an active customer; paid sales may link a customer',
    () async {
      final customer = await customers().save(CustomerInput(name: 'Ana'));
      await makeDraft();
      final quote = await sales.prepare(storeId);
      await expectLater(
        sales.begin(quote, [], credit: quote.header.total),
        throwsFormatException,
      );
      await customers().setArchived(customer, archived: true);
      await expectLater(
        sales.begin(
          quote,
          [],
          customerId: customer.id,
          credit: quote.header.total,
        ),
        throwsStateError,
      );
      final archived = (await customers().page(
        '',
        0,
        archived: true,
      )).items.single;
      await customers().setArchived(archived, archived: false);
      final plan = await sales.begin(
        quote,
        cash(quote),
        customerId: customer.id,
      );
      await sales.confirmPayment(storeId, plan.id, 0);
      final sale = await sales.complete(storeId, plan.id);
      expect(sale.customer?.credit.minorUnits, 0);
      expect(await customers().history(customer.id, 0), isEmpty);
    },
  );

  test(
    'v10 pending paid checkout remains recoverable after migration',
    () async {
      await makeDraft();
      final quote = await sales.prepare(storeId);
      final plan = await sales.begin(quote, cash(quote));
      await sales.confirmPayment(storeId, plan.id, 0);
      await db.close();
      final legacy = sqlite3.open(file.path);
      try {
        removeV11CustomerCredit(legacy);
        legacy.execute('PRAGMA user_version = 10');
      } finally {
        legacy.close();
        open();
      }
      final recovered = (await sales.pending(storeId))!;
      expect(recovered.customer, isNull);
      expect(recovered.isFullyConfirmed, isTrue);
      final sale = await sales.complete(storeId, recovered.id);
      expect(sale.customer, isNull);
      expect(sale.quote.matches(quote), isTrue);
    },
  );

  test('v7 upgrade retains finalized sales and adds recovery tables', () async {
    await makeDraft();
    final quote = await sales.prepare(storeId);
    final sale = await sales.finalize(quote, cash(quote));
    await db.close();
    final old = sqlite3.open(file.path);
    try {
      removeV11CustomerCredit(old);
      for (final trigger in [
        'stock_bounds_insert',
        'stock_bounds_update',
        'stock_unit_guard',
        'stock_archive_guard',
        'catalog_revision_insert',
        'catalog_revision_update',
        'catalog_revision_delete',
      ]) {
        old.execute('DROP TRIGGER $trigger');
      }
      old.execute('DROP TABLE customer_account_entries');
      old.execute('DROP TABLE customer_records');
      old.execute('DROP TABLE catalog_selection_revision');
      old.execute('ALTER TABLE catalog_products DROP COLUMN stock_steps');
      old.execute('ALTER TABLE catalog_products DROP COLUMN reserved_steps');
      old.execute('DROP TRIGGER checkout_lock_update');
      old.execute('DROP TRIGGER checkout_lock_delete');
      old.execute('DROP TABLE checkout_attempt_records');
      old.execute('PRAGMA user_version = 7');
    } finally {
      old.close();
      open();
    }
    expect((await sales.find(storeId, sale.id))!.quote.matches(quote), isTrue);
    expect(await sales.pending(storeId), isNull);
    expect((await db.select(db.catalogProducts).getSingle()).stockSteps, 0);
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(stockSteps: Value(10000)));
    await makeDraft();
    final next = await sales.prepare(storeId);
    expect((await sales.begin(next, cash(next))).confirmedCount, 0);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );
  });

  test('v6 upgrade retains products and active drafts', () async {
    final draft = await makeDraft();
    await db.close();
    final old = sqlite3.open(file.path);
    try {
      removeV11CustomerCredit(old);
      for (final trigger in [
        'stock_bounds_insert',
        'stock_bounds_update',
        'stock_unit_guard',
        'stock_archive_guard',
        'catalog_revision_insert',
        'catalog_revision_update',
        'catalog_revision_delete',
      ]) {
        old.execute('DROP TRIGGER $trigger');
      }
      old.execute('DROP TABLE customer_account_entries');
      old.execute('DROP TABLE customer_records');
      old.execute('DROP TABLE catalog_selection_revision');
      old.execute('ALTER TABLE catalog_products DROP COLUMN stock_steps');
      old.execute('ALTER TABLE catalog_products DROP COLUMN reserved_steps');
      old.execute('DROP TRIGGER checkout_lock_update');
      old.execute('DROP TRIGGER checkout_lock_delete');
      old.execute('DROP TABLE checkout_attempt_records');
      old.execute('DROP TABLE sale_payment_records');
      old.execute('DROP TABLE sale_line_records');
      old.execute('DROP TABLE sale_records');
      old.execute('PRAGMA user_version = 6');
    } finally {
      old.close();
      open();
    }
    expect((await drafts.loadActive(storeId, currency))!.id, draft.id);
    expect((await db.select(db.catalogProducts).getSingle()).stockSteps, 0);
    await expectLater(
      sales.prepare(storeId),
      throwsA(
        isA<CheckoutException>().having(
          (e) => e.reason,
          'reason',
          CheckoutFailure.insufficientStock,
        ),
      ),
    );
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(stockSteps: Value(10000)));
    expect((await sales.prepare(storeId)).lines.single.name, product.name);
    expect(await sales.history(storeId), isEmpty);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );
  });
}
