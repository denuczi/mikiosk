import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/app/documents/document_sources.dart';
import 'package:mikiosk/app/documents/document_value.dart';
import 'package:mikiosk/core/presentation/money_display.dart';
import 'package:mikiosk/l10n/generated/app_localizations_en.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/clock.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/cash/data/drift_cash_repository.dart';
import 'package:mikiosk/features/customers/data/drift_customer_repository.dart';
import 'package:mikiosk/features/customers/domain/customer.dart';
import 'package:mikiosk/features/expenses/data/drift_expense_repository.dart';
import 'package:mikiosk/features/expenses/domain/expense.dart';
import 'package:mikiosk/features/promotions/data/drift_promotion_repository.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/reports/data/drift_business_report_repository.dart';
import 'package:mikiosk/features/reports/domain/business_report.dart';
import 'package:mikiosk/features/sales/data/drift_draft_repository.dart';
import 'package:mikiosk/features/sales/data/drift_sale_return_repository.dart';
import 'package:mikiosk/features/sales/data/drift_sales_repository.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';
import 'package:mikiosk/features/sales/domain/sale_return.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/features/taxes/data/drift_tax_repository.dart';

final class _Clock implements Clock {
  _Clock(this.ms);
  int ms;
  @override
  DateTime nowUtc() => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));
  const id = '59f819be-b15b-4717-b4b3-a09af110feba';
  const device = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  const productId = '69f819be-b15b-4717-b4b3-a09af110feba';
  const ids = UuidV7Generator();
  final currency = Currency('USD', 2);
  const all = (fromUtcMs: null, untilUtcMs: null);
  late AppDatabase db;
  late _Clock clock;
  late DriftBusinessReportRepository reports;
  late DriftSalesRepository sales;
  late DriftDraftRepository drafts;
  late StoreConfiguration store;
  late DriftCashRepository drawer;
  late CatalogItem product;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = _Clock(2000);
    store = StoreConfiguration(
      id: id,
      businessName: 'Shop',
      countryPackId: 'generic',
      countryPackVersion: 1,
      currencyCode: 'USD',
      locale: 'en',
      deviceId: device,
      createdAtUtcMs: 1000,
      updatedAtUtcMs: 1000,
      rowVersion: 1,
    );
    final stores = DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    await stores.create(store);
    reports = DriftBusinessReportRepository(
      db,
      id,
      currency,
      clock,
      access: const CommercialAccess.unprotected(),
    );
    drafts = DriftDraftRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    sales = DriftSalesRepository(
      database: db,
      pack: CountryPack(
        id: 'generic',
        version: 1,
        locale: 'en',
        currency: currency,
        cashRoundingMinorUnits: 1,
        fiscalMode: 'non_fiscal',
      ),
      stores: stores,
      readPromotions: DriftPromotionRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).readRules,
      readTaxes: DriftTaxRepository(
        db,
        access: const CommercialAccess.unprotected(),
      ).readRules,
      clock: clock,
      ids: ids,
      access: const CommercialAccess.unprotected(),
    );
    drawer = DriftCashRepository(
      db,
      store,
      currency,
      clock,
      access: const CommercialAccess.unprotected(),
    );
    product = CatalogItem(
      id: productId,
      name: 'Coffee',
      categoryId: null,
      barcode: null,
      isActive: true,
      rowVersion: 1,
      unit: QuantityUnit.kilogram,
      price: Money(1000, currency),
    );
    await db
        .into(db.catalogProducts)
        .insert(
          CatalogProductsCompanion.insert(
            id: productId,
            name: product.name,
            priceMinor: 1000,
            currencyCode: 'USD',
            currencyFractionDigits: 2,
            unitCode: const Value('kilogram'),
            stockSteps: const Value(10000),
            deviceId: device,
            createdAt: 1000,
            updatedAt: 1000,
            rowVersion: 1,
          ),
        );
  });
  tearDown(() async => db.close());

  Future<String> sell() async {
    await drawer.open(Money(1000, currency));
    await drafts.saveActive(
      SavedDraft(
        id: ids.next(),
        storeId: id,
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
    final quote = await sales.prepare(id);
    final sale = await sales.finalize(quote, [
      PaymentInput(
        kind: PaymentKind.cash,
        applied: quote.header.total,
        received: Money(1000, currency),
      ),
    ]);
    return sale.id;
  }

  test(
    'PDF product snapshot respects all pages, filters and scaled stock',
    () async {
      final sources = DocumentSources(
        db,
        AppLocalizationsEn(),
        MoneyDisplay.forLocale('en'),
        'en',
        access: const CommercialAccess.unprotected(),
      );
      final filtered = await db.transaction(
        () => sources.products(
          const CatalogPageQuery(
            scope: CatalogPageScope.live,
            search: 'does not exist',
          ),
          false,
        ),
      );
      expect(filtered.tables.last.rows, isEmpty);
      for (var i = 0; i < 101; i++) {
        await db
            .into(db.catalogProducts)
            .insert(
              CatalogProductsCompanion.insert(
                id: ids.next(),
                name: 'Extra $i',
                priceMinor: 100,
                currencyCode: 'USD',
                currencyFractionDigits: 2,
                stockSteps: const Value(1),
                deviceId: device,
                createdAt: 1000,
                updatedAt: 1000,
                rowVersion: 1,
              ),
            );
      }
      final full = await db.transaction(
        () => sources.products(
          const CatalogPageQuery(
            scope: CatalogPageScope.live,
            search: 'does not exist',
          ),
          true,
        ),
      );
      expect(full.tables.last.rows.length, 102);
      final coffee = full.tables.last.values.singleWhere(
        (row) => row.first == 'Coffee',
      );
      expect((coffee.last as DocumentValue).value, Money(10000, currency));
      expect((coffee[7] as DocumentValue).value, isNull);
      expect(
        full.tables.last.rows.singleWhere((r) => r.first == 'Coffee').last,
        'USD 100.00',
      );
      expect(
        full.tables.first.rows.any((row) => row.last == 'USD 201.00'),
        isTrue,
      );
      expect(
        full.tables.last.rows.singleWhere((r) => r.first == 'Coffee')[7],
        'Not available',
      );
    },
  );

  test(
    'customer PDF omits personal contact details unless explicitly selected',
    () async {
      final customers = DriftCustomerRepository(
        db,
        id,
        device,
        currency,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      final customer = await customers.save(
        CustomerInput(
          name: 'Ana',
          phone: '12345',
          email: 'ana@example.com',
          address: 'Street 10',
        ),
      );
      await customers.postEntry(
        customer,
        AccountEntryKind.debt,
        Money(500, currency),
      );
      final sources = DocumentSources(
        db,
        AppLocalizationsEn(),
        MoneyDisplay.forLocale('en'),
        'en',
        access: const CommercialAccess.unprotected(),
      );
      final plain = await db.transaction(
        () => sources.customers(customers, '', false, false),
      );
      expect(plain.tables.last.rows.single, ['Ana', 'Active', 'USD 5.00']);
      final contacts = await db.transaction(
        () => sources.customers(customers, '', false, false, contacts: true),
      );
      expect(contacts.tables.last.rows.single, [
        'Ana',
        'Active',
        '12345',
        'ana@example.com',
        'Street 10',
        'USD 5.00',
      ]);
    },
  );

  test(
    'sales PDF uses original history filters and finalized returns',
    () async {
      final saleId = await sell();
      clock.ms = 3000;
      final returns = DriftSaleReturnRepository(
        db,
        sales,
        store,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      final plan = await returns.preview(saleId, SaleReturnKind.refund, [
        (position: 0, quantity: 125, restock: true),
      ]);
      final returnId = returns.newId();
      await returns.prepare(plan, returnId, 'Refund');
      await returns.commit(plan, returnId, 'Refund', confirmed: true);
      final sources = DocumentSources(
        db,
        AppLocalizationsEn(),
        MoneyDisplay.forLocale('en'),
        'en',
        access: const CommercialAccess.unprotected(),
      );
      final none = await db.transaction(
        () => sources.sales(
          sales,
          reports,
          id,
          const SaleHistoryFilter(idPrefix: 'ffffffff'),
          false,
        ),
      );
      expect(none.tables.last.rows, isEmpty);
      final result = await db.transaction(
        () => sources.sales(
          sales,
          reports,
          id,
          const SaleHistoryFilter(idPrefix: 'ffffffff'),
          true,
        ),
      );
      expect(result.tables.last.rows.single.first, saleId);
      expect(result.tables.last.rows.single[4], 'USD 3.75');
      expect(result.tables.last.rows.single[5], 'USD 1.25');
      expect(result.tables.last.rows.single[6], 'USD 2.50');
      expect(
        result.tables.first.rows.any((row) => row.last == 'Not available'),
        isTrue,
      );
    },
  );

  test(
    'current aggregates reuse only unchanged transactional revisions',
    () async {
      final first = await reports.load(currency, all, reuseCurrentAssets: true);
      final second = await reports.load(Currency('ARS', 2), (
        fromUtcMs: 1,
        untilUtcMs: 100,
      ), reuseCurrentAssets: true);
      expect(identical(second.inventory, first.inventory), isTrue);
      expect(identical(second.debts, first.debts), isTrue);
      final customers = DriftCustomerRepository(
        db,
        id,
        device,
        currency,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      final customer = await customers.save(CustomerInput(name: 'Buyer'));
      await customers.postEntry(
        customer,
        AccountEntryKind.debt,
        Money(321, currency),
      );
      final debtChanged = await reports.load(
        currency,
        all,
        reuseCurrentAssets: true,
      );
      expect(identical(debtChanged.inventory, first.inventory), isTrue);
      expect(debtChanged.debts.single.balance, Money(321, currency));
      expect(identical(debtChanged.debts, first.debts), isFalse);
      await db
          .update(db.catalogProducts)
          .write(const CatalogProductsCompanion(priceMinor: Value(2000)));
      final stockChanged = await reports.load(
        currency,
        all,
        reuseCurrentAssets: true,
      );
      expect(stockChanged.inventory.retail, Money(20000, currency));
      expect(identical(stockChanged.debts, debtChanged.debts), isTrue);
      final fresh = await reports.load(currency, all);
      expect(identical(fresh.inventory, stockChanged.inventory), isFalse);
      expect(fresh.inventory.retail, stockChanged.inventory.retail);
      expect(fresh.debts.single.balance, stockChanged.debts.single.balance);
    },
  );

  test(
    'obsolete report exits at a checkpoint and does not block the next request',
    () async {
      var checks = 0;
      late final ReportRequest request;
      request = ReportRequest(
        onCheck: () {
          checks++;
          if (checks == 4) {
            request.cancel();
          }
        },
      );
      await expectLater(
        reports.load(currency, all, request: request, reuseCurrentAssets: true),
        throwsA(isA<ReportRequestCancelled>()),
      );
      expect(checks, 4);
      final current = await reports.load(
        currency,
        all,
        reuseCurrentAssets: true,
      );
      expect(current.inventory.retail, Money(10000, currency));
      final cancelled = ReportRequest()..cancel();
      await expectLater(
        reports.trend(currency, ReportTrend.year, request: cancelled),
        throwsA(isA<ReportRequestCancelled>()),
      );
    },
  );

  test('document snapshot stops when its caller is no longer active', () async {
    var checks = 0;
    final sources = DocumentSources(
      db,
      AppLocalizationsEn(),
      MoneyDisplay.forLocale('en'),
      'en',
      access: const CommercialAccess.unprotected(),
      checkActive: () {
        if (++checks == 3) {
          throw StateError('Export closed');
        }
      },
    );
    await expectLater(
      db.transaction(
        () => sources.products(
          const CatalogPageQuery(scope: CatalogPageScope.live),
          false,
        ),
      ),
      throwsStateError,
    );
    expect(checks, 3);
    expect(
      (await reports.load(currency, all)).inventory.retail,
      Money(10000, currency),
    );
  });

  test('physical stock is multiplied by scaled quantity and debts sum current balances', () async {
    final customers = DriftCustomerRepository(
      db,
      id,
      device,
      currency,
      clock,
      ids,
      access: const CommercialAccess.unprotected(),
    );
    final a = await customers.save(CustomerInput(name: 'A'));
    final b = await customers.save(CustomerInput(name: 'B'));
    final debtor = await customers.postEntry(
      a,
      AccountEntryKind.debt,
      Money(500, currency),
    );
    await customers.postEntry(
      debtor,
      AccountEntryKind.repayment,
      Money(200, currency),
    );
    await customers.postEntry(b, AccountEntryKind.debt, Money(120, currency));
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(600)));
    final result = await reports.load(currency, all);
    expect(result.inventory.retail, Money(10000, currency));
    expect(result.inventory.knownCost, Money(6000, currency));
    expect(result.debts.single.balance, Money(420, currency));
    expect(result.debts.single.debtors, 2);
    expect(result.sales.netBilled, Money(0, currency));
    final foreign = await reports.load(Currency('ARS', 2), all);
    expect(foreign.sales.netBilled, Money(0, Currency('ARS', 2)));
    expect(foreign.inventory.retail, result.inventory.retail);
    expect(foreign.debts.single.balance, result.debts.single.balance);
  });

  test('historical profit, period refunds and cash are reconciled without double counting', () async {
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(600)));
    final saleId = await sell();
    await db
        .update(db.catalogProducts)
        .write(const CatalogProductsCompanion(costMinor: Value(800)));
    clock.ms = 3000;
    final returns = DriftSaleReturnRepository(
      db,
      sales,
      store,
      clock,
      ids,
      access: const CommercialAccess.unprotected(),
    );
    final plan = await returns.preview(saleId, SaleReturnKind.refund, [
      (position: 0, quantity: 125, restock: true),
    ]);
    final returnId = returns.newId();
    await returns.prepare(plan, returnId, 'Refund');
    await returns.commit(plan, returnId, 'Refund', confirmed: true);
    final expenses = DriftExpenseRepository(
      db,
      store,
      currency,
      clock,
      ids,
      access: const CommercialAccess.unprotected(),
    );
    await expenses.createCategory(
      'Electricity',
      nature: ExpenseNature.operating,
    );
    await expenses.record(
      ExpenseInput(
        id: expenses.newId(),
        categoryId: (await expenses.categories()).single.id,
        description: 'Bill',
        amount: Money(80, currency),
        payment: PaymentKind.bankTransfer,
      ),
    );
    final report = await reports.load(currency, all);
    expect(report.sales.netBilled, Money(250, currency));
    expect(report.sales.knownCost, Money(150, currency));
    expect(report.sales.grossProfit, Money(100, currency));
    expect(report.operatingResult, Money(20, currency));
    expect(report.inventory.retail, Money(9750, currency));
    expect(report.inventory.knownCost, Money(7800, currency));
    expect(report.cash.salesCash, Money(375, currency));
    expect(report.cash.refunds, Money(125, currency));
    expect(report.cash.withdrawals, Money(125, currency));
    expect(report.cash.openExpected, Money(1250, currency));
    expect(report.products.single.amount, Money(250, currency));
    final trend = await reports.trend(currency, ReportTrend.year);
    expect(trend.last.expenses, Money(80, currency));
    final first = await reports.load(currency, (
      fromUtcMs: 2000,
      untilUtcMs: 3000,
    ));
    expect(first.sales.netBilled, Money(375, currency));
    expect(first.sales.grossProfit, Money(150, currency));
    final later = await reports.load(currency, (
      fromUtcMs: 3000,
      untilUtcMs: 4000,
    ));
    expect(later.sales.netRevenue, Money(-125, currency));
    expect(later.sales.grossProfit, Money(-50, currency));
    final history = await reports.history(
      SaleHistoryFilter(idPrefix: saleId, fromUtcMs: 2000, untilUtcMs: 3000),
    );
    expect(history.single.netBilled, Money(250, currency));
    expect(
      await reports.history(const SaleHistoryFilter(idPrefix: 'bad%')),
      isEmpty,
    );
  });

  test('missing historical costs do not become zero and twelve months include current month', () async {
    await sell();
    final report = await reports.load(currency, all);
    expect(report.sales.missingCosts, 1);
    expect(report.sales.grossProfit, isNull);
    expect(report.operatingResult, isNull);
    expect(report.inventory.missingCosts, 1);
    final buckets = await reports.trend(currency, ReportTrend.year);
    expect(buckets.length, 12);
    expect(buckets.last.start.month, clock.nowUtc().toLocal().month);
    expect(buckets.last.revenue, Money(375, currency));
  });

  test(
    'expense-only years and later reversals are represented in the trend',
    () async {
      clock.ms = DateTime(2025, 12, 15, 12).millisecondsSinceEpoch;
      final expenses = DriftExpenseRepository(
        db,
        store,
        currency,
        clock,
        ids,
        access: const CommercialAccess.unprotected(),
      );
      await expenses.createCategory(
        'Services',
        nature: ExpenseNature.operating,
      );
      final category = (await expenses.categories()).single;
      final id = expenses.newId();
      await expenses.record(
        ExpenseInput(
          id: id,
          categoryId: category.id,
          description: 'Bill',
          amount: Money(500, currency),
          payment: PaymentKind.bankTransfer,
        ),
      );
      final original = await expenses.history();
      clock.ms = DateTime(2026, 1, 15, 12).millisecondsSinceEpoch;
      await expenses.reverse(original.single, expenses.newId(), 'Refund', null);
      final annual = await reports.trend(currency, ReportTrend.allYears);
      expect(annual.map((b) => b.start.year), [2025, 2026]);
      expect(annual.map((b) => b.expenses.minorUnits), [500, -500]);
      expect(annual.every((b) => b.revenue.minorUnits == 0), isTrue);
      final foreign = await reports.trend(
        Currency('ARS', 2),
        ReportTrend.allYears,
      );
      expect(foreign, isEmpty);
    },
  );
}
