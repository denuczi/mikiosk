import 'package:intl/intl.dart';

import '../../features/access/domain/access_policy.dart';
import '../../features/access/domain/commercial_access.dart';
import '../../core/data/app_database.dart';
import '../../core/data/uuid_v7_generator.dart';
import '../../core/domain/history_date_range.dart';
import '../../core/domain/money.dart';
import '../../core/domain/quantity.dart';
import '../../core/presentation/money_display.dart';
import '../../features/catalog/data/drift_catalog_repository.dart';
import '../../features/catalog/domain/catalog_models.dart';
import '../../features/catalog/domain/stock_quantity.dart';
import '../../features/customers/domain/customer.dart';
import '../../features/inventory/domain/inventory_history.dart';
import '../../features/inventory/presentation/inventory_format.dart'
    show inventoryKindLabel;
import '../../features/expenses/domain/expense.dart';
import '../../features/cash/domain/cash_session.dart';
import '../../features/reports/domain/business_report.dart';
import '../../features/sales/domain/price_calculation.dart';
import '../../features/sales/domain/sale_history_filter.dart'
    show SaleHistoryFilter;
import '../../features/sales/domain/sales_repository.dart';
import '../../features/sales/domain/sale_return.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/payment_kind_label.dart';
import 'pdf_document.dart';
import 'document_value.dart';

/// Query adapters use the same filters and domain objects as the workspaces.
/// The caller holds a single read transaction until the snapshot is complete.
final class DocumentSources {
  DocumentSources(
    this.db,
    this.l,
    this.display,
    this.locale, {
    required this._access,
    this._checkActive,
  }) : _date = DateFormat.yMMMd(locale).add_jm();
  final CommercialAccess _access;
  final void Function()? _checkActive;
  final AppDatabase db;
  final AppLocalizations l;
  final MoneyDisplay display;
  final DateFormat _date;
  final String locale;

  DocumentValue amount(Money? money) => DocumentValue(
    money == null ? l.pdfUnknown : display.formatWithCode(money),
    money,
  );
  DocumentValue date(int timestamp) => DocumentValue(
    _date.format(DateTime.fromMillisecondsSinceEpoch(timestamp)),
    DateTime.fromMillisecondsSinceEpoch(timestamp),
  );
  DocumentValue _qty(int steps, QuantityUnit unit) => DocumentValue(
    '${steps < 0 ? '-' : ''}${StockQuantity.decimal(steps.abs(), unit).replaceAll('.', display.decimalSeparator)} ${unit == QuantityUnit.each ? l.inventoryUnitShort : unit.symbol}',
    steps,
    unit: unit,
  );
  String _optional(String? value) =>
      value == null || value.isEmpty ? '-' : value;
  List<String> dates(int? from, int? until) => [
    if (from == null && until == null)
      l.salesAllDates
    else ...[
      if (from != null) '${l.pdfFrom}: ${date(from)}',
      if (until != null) '${l.pdfUntil}: ${date(until - 1)}',
    ],
  ];
  PdfTableData _metrics(String title, List<List<Object>> rows) => PdfTableData(
    title,
    [l.pdfIndicator, l.pdfValue],
    rows,
    weights: [2.4, 1],
    numeric: {1},
  );
  void _checkpoint(AccessAction action) {
    _checkActive?.call();
    _access.require(action);
  }

  void _check(int count) {
    if (count > pdfRecordLimit) {
      throw const PdfLimitException();
    }
  }

  String _scope(CatalogPageScope scope) => switch (scope) {
    CatalogPageScope.live => l.pdfLiveProducts,
    CatalogPageScope.active || CatalogPageScope.sellable => l.customerActive,
    CatalogPageScope.inactive => l.inactive,
    CatalogPageScope.outOfStock => l.inventoryActiveOutOfStock,
    CatalogPageScope.archived => l.customerArchived,
  };

  Future<PdfContent> products(CatalogPageQuery filter, bool all) async {
    _checkpoint(AccessAction.exportBulkData);
    final repository = DriftCatalogRepository(
      db,
      const UuidV7Generator(),
      access: _access,
    );
    final scope = all && filter.scope != CatalogPageScope.archived
        ? CatalogPageScope.live
        : filter.scope;
    final search = all ? '' : filter.search;
    final category = all ? null : filter.categoryId;
    final names = {
      for (final row in await db.select(db.catalogCategories).get())
        row.id: row.name,
    };
    final rows = <List<Object>>[];
    final retail = <Currency, Money>{};
    final cost = <Currency, Money>{};
    var missing = 0;
    var total = 0;
    for (var offset = 0; ; offset += 100) {
      _checkpoint(AccessAction.exportBulkData);
      final query = CatalogPageQuery(
        scope: scope,
        search: search,
        categoryId: category,
        offset: offset,
        limit: 100,
      );
      final List<CatalogItem> items;
      if (offset == 0) {
        final page = await repository.readPage(query);
        total = page.total;
        _check(total);
        items = page.items;
      } else {
        items = await repository.readPageItems(query);
      }
      _checkpoint(AccessAction.exportBulkData);
      for (final p in items) {
        _check(rows.length + 1);
        final stockValue = p.stockSteps == 0
            ? Money(0, p.price.currency)
            : PricingMath.extendedPrice(
                p.price,
                ExactQuantity(p.stockSteps, p.unit),
              );
        retail.update(
          p.price.currency,
          (v) => v + stockValue,
          ifAbsent: () => stockValue,
        );
        final unitCost = p.cost;
        if (unitCost != null) {
          final value = p.stockSteps == 0
              ? Money(0, unitCost.currency)
              : PricingMath.extendedPrice(
                  unitCost,
                  ExactQuantity(p.stockSteps, p.unit),
                );
          cost.update(
            unitCost.currency,
            (v) => v + value,
            ifAbsent: () => value,
          );
        } else if (p.stockSteps > 0) {
          missing++;
        }
        rows.add([
          p.name,
          _optional(p.barcode),
          names[p.categoryId] ?? l.noCategory,
          scope == CatalogPageScope.archived
              ? l.customerArchived
              : (p.isActive ? l.customerActive : l.inactive),
          _qty(p.stockSteps, p.unit),
          _qty(p.reservedSteps, p.unit),
          DocumentValue(
            '${amount(p.price)} / ${p.unit == QuantityUnit.each ? l.inventoryUnitShort : p.unit.symbol}',
            p.price,
            unit: p.unit,
          ),
          amount(p.cost),
          amount(stockValue),
        ]);
      }
      if (offset + items.length >= total) {
        break;
      }
      if (items.isEmpty) {
        throw StateError('Catalog page changed');
      }
    }
    if (rows.length != total) {
      throw StateError('Catalog page changed');
    }
    return PdfContent(
      l.productsSection,
      [
        _metrics(l.reportInventory, [
          [l.pdfRecordCount, total],
          for (final value in retail.values)
            [l.reportRetailValue, amount(value)],
          for (final value in cost.values)
            [
              missing == 0 ? l.reportInventoryCost : l.reportPartialCostShort,
              amount(value),
            ],
          [l.reportStockMissingCost, missing],
        ]),
        PdfTableData(
          l.productsSection,
          [
            l.productName,
            l.pdfBarcode,
            l.expenseCategory,
            l.managementStatus,
            l.inventoryPhysical,
            l.inventoryReserved,
            l.pdfUnitPrice,
            l.productCost,
            l.reportRetailShort,
          ],
          rows,
          weights: [2.0, 1.15, 1.2, 0.95, 1.0, 1.0, 1.4, 1.35, 1.4],
          numeric: {4, 5, 6, 7, 8},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: [
        _scope(scope),
        if (search.isNotEmpty) '${l.pdfSearch}: $search',
        '${l.expenseCategory}: ${category == null ? l.productAllCategories : names[category] ?? l.noCategory}',
      ],
      notes: [l.pdfInventorySelection, if (missing > 0) l.reportCostPartial],
    );
  }

  Future<PdfContent> customers(
    CustomerRepository repo,
    String search,
    bool archived,
    bool all, {
    bool contacts = false,
  }) async {
    _checkpoint(AccessAction.exportBulkData);
    final term = all ? '' : search;
    final rows = <List<Object>>[];
    final balances = <Currency, Money>{};
    var total = 0;
    var debtors = 0;
    for (var offset = 0; ; offset += customerPageSize) {
      _checkpoint(AccessAction.exportBulkData);
      final page = await repo.page(term, offset, archived: archived);
      _checkpoint(AccessAction.exportBulkData);
      total = page.total;
      _check(total);
      for (final c in page.items) {
        final d = c.details;
        balances.update(
          c.balance.currency,
          (v) => v + c.balance,
          ifAbsent: () => c.balance,
        );
        if (c.balance.minorUnits > 0) {
          debtors++;
        }
        rows.add([
          d.name,
          archived ? l.customerArchived : l.customerActive,
          if (contacts) ...[
            _optional(d.phone),
            _optional(d.email),
            _optional(d.address),
          ],
          amount(c.balance),
        ]);
      }
      if (offset + page.items.length >= total) {
        break;
      }
      if (page.items.isEmpty) {
        throw StateError('Customer page changed');
      }
    }
    return PdfContent(
      l.customersTitle,
      [
        _metrics(l.reportDebt, [
          [l.pdfRecordCount, total],
          [l.reportDebtors, debtors],
          for (final value in balances.values)
            [l.customerOutstanding, amount(value)],
        ]),
        PdfTableData(
          l.customersTitle,
          [
            l.pdfName,
            l.managementStatus,
            if (contacts) ...[
              l.customerPhone,
              l.customerEmail,
              l.customerAddress,
            ],
            l.customerOutstanding,
          ],
          rows,
          weights: contacts ? [1.6, .8, 1.2, 1.7, 1.8, 1.4] : [2.2, 1, 1.5],
          numeric: {contacts ? 5 : 2},
        ),
      ],
      xlsxListOnly: true,
      scope: [
        archived ? l.customerArchived : l.customerActive,
        if (term.isNotEmpty) '${l.pdfSearch}: $term',
      ],
      landscape: contacts,
      notes: [contacts ? l.pdfPrivateDocument : l.pdfCustomerPrivacy],
    );
  }

  List<List<Object>> salesMetrics(SalesReport r) => [
    [l.reportSaleCount, r.count],
    [l.reportReturnCount, r.returnCount],
    [l.reportBeforeDiscounts, amount(r.gross)],
    [l.reportDiscounts, amount(r.discounts)],
    [l.reportBilled, amount(r.invoiced)],
    [l.reportRefunded, amount(r.refunded)],
    [l.reportNetBilled, amount(r.netBilled)],
    [l.reportNetTax, amount(r.tax)],
    [l.reportRevenue, amount(r.netRevenue)],
    [l.reportKnownCost, amount(r.knownCost)],
    [l.reportMissingCosts, r.missingCosts],
    [l.reportGrossProfit, amount(r.grossProfit)],
    [l.reportCredit, amount(r.credit)],
  ];

  Future<PdfContent> sales(
    SalesRepository repo,
    BusinessReportRepository reports,
    String storeId,
    SaleHistoryFilter filter,
    bool all, {
    String? customerId,
    String? customerName,
  }) async {
    _checkpoint(AccessAction.exportBulkData);
    final selected = all ? const SaleHistoryFilter() : filter;
    final rows = <List<Object>>[];
    SaleHistoryCursor? before;
    while (true) {
      _checkpoint(AccessAction.exportBulkData);
      final page = await repo.history(
        storeId,
        customerId: customerId,
        filter: selected,
        before: before,
        limit: 100,
      );
      _checkpoint(AccessAction.exportBulkData);
      for (final sale in page) {
        _check(rows.length + 1);
        rows.add([
          sale.id,
          date(sale.finalizedAtUtcMs),
          sale.customerName ?? l.salesNoCustomer,
          sale.cancelled
              ? l.returnCancelled
              : sale.fullyReturned
              ? l.returnComplete
              : sale.hasReturns
              ? l.returnPartial
              : l.pdfRecorded,
          amount(sale.total),
          amount(sale.refunded),
          amount(sale.total - sale.refunded),
          amount(sale.credit),
        ]);
      }
      if (page.length < 100) {
        break;
      }
      before = (finalizedAtUtcMs: page.last.finalizedAtUtcMs, id: page.last.id);
    }
    final totals = await reports.history(
      selected,
      customerId: customerId,
      request: ReportRequest(onCheck: _checkActive),
    );
    _checkpoint(AccessAction.exportBulkData);
    return PdfContent(
      l.salesHistoryTitle,
      [
        for (final r in totals)
          _metrics(
            '${l.reportHistoryTitle} - ${r.gross.currency.code}',
            salesMetrics(r),
          ),
        PdfTableData(
          l.salesHistoryTitle,
          [
            l.pdfSaleId,
            l.inventoryDateTime,
            l.customersTitle,
            l.managementStatus,
            l.returnOriginalTotal,
            l.returnRefunded,
            l.returnRemainingValue,
            l.salesOriginalCredit,
          ],
          rows,
          weights: [1.5, 1.35, 1.4, 1.25, 1.35, 1.35, 1.35, 1.35],
          numeric: {4, 5, 6, 7},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: [
        ...dates(selected.fromUtcMs, selected.untilUtcMs),
        if (selected.normalizedPrefix.isNotEmpty)
          '${l.pdfSaleId}: ${selected.normalizedPrefix}',
        if (customerId != null)
          '${l.customersTitle}: ${customerName ?? customerId}',
      ],
      notes: [
        l.reportHistoryScope,
        if (totals.any((r) => r.missingCosts > 0)) l.reportProfitIncomplete,
      ],
    );
  }

  Future<PdfContent> sale(
    SalesRepository repo,
    SaleReturnRepository? returns,
    String storeId,
    String id,
  ) async {
    _checkpoint(AccessAction.printReceipt);
    final sale = await repo.find(storeId, id);
    if (sale == null) {
      throw StateError('Sale no longer available');
    }
    final state = returns == null ? null : await returns.load(id);
    final header = sale.quote.header;
    _check(sale.quote.lines.length);
    final refunded = state == null
        ? null
        : Money(state.refundedMinor, header.currency);
    return PdfContent(
      l.pdfSaleDocument,
      [
        _metrics(l.salesBreakdown, [
          [l.subtotal, amount(header.subtotal)],
          [l.salesLineDiscount, amount(header.lineDiscount)],
          [l.orderDiscount, amount(header.orderDiscount)],
          [l.salesPromotionDiscount, amount(header.promotionDiscount)],
          [l.salesTaxIncluded, amount(header.includedTax)],
          [l.salesTaxAdded, amount(header.addedTax)],
          [l.returnOriginalTotal, amount(header.total)],
          [
            l.salesOriginalCredit,
            amount(sale.customer?.credit ?? Money(0, header.currency)),
          ],
          if (refunded != null) ...[
            [l.returnRefunded, amount(refunded)],
            [l.returnRemainingValue, amount(header.total - refunded)],
          ],
        ]),
        PdfTableData(
          l.salesItems,
          [
            l.productName,
            l.pdfQuantity,
            l.pdfUnitPrice,
            l.reportDiscounts,
            l.reportNetTax,
            l.salesTotal,
          ],
          [
            for (final line in sale.quote.lines)
              [
                line.name,
                _qty(line.quantity, line.unit),
                amount(line.unitPrice),
                amount(
                  line.lineDiscount +
                      line.orderDiscount +
                      line.promotionDiscount,
                ),
                amount(line.tax),
                amount(line.total),
              ],
          ],
          weights: [2, 1, 1.2, 1.2, 1.2, 1.2],
          numeric: {1, 2, 3, 4, 5},
        ),
        PdfTableData(
          l.salesPayments,
          [l.expensePayment, l.salesPaid, l.paymentReceived, l.paymentChange],
          [
            for (final payment in sale.payments)
              [
                paymentKindLabel(l, payment.kind),
                amount(payment.applied),
                amount(payment.received),
                amount(payment.change),
              ],
          ],
          weights: [1.3, 1, 1, 1],
          numeric: {1, 2, 3},
        ),
        if (state != null && state.count > 0)
          PdfTableData(
            l.returnRecentOnly,
            [
              l.pdfNumber,
              l.inventoryDateTime,
              l.inventoryReason,
              l.returnTotal,
            ],
            [
              for (final event in state.recent)
                [
                  event.id,
                  date(event.recordedAt),
                  event.reason,
                  amount(Money(event.totalMinor, header.currency)),
                ],
            ],
            weights: [1.2, 1.2, 2.4, 1.3],
            numeric: {3},
          ),
      ],
      landscape: true,
      receipt: true,
      scope: [
        '${l.pdfSaleId}: $id',
        date(sale.finalizedAtUtcMs).label,
        sale.customer?.name ?? l.salesNoCustomer,
        l.pdfNonFiscal,
      ],
      notes: [
        l.pdfCurrentIdentity,
        l.pdfNonFiscal,
        if (state == null)
          l.pdfOriginalOnly
        else if (state.count > state.recent.length)
          l.returnRecentOnly,
      ],
    );
  }

  String _nature(ExpenseNature n) => switch (n) {
    ExpenseNature.operating => l.expenseNatureOperating,
    ExpenseNature.inventory => l.expenseNatureInventory,
    ExpenseNature.investment => l.expenseNatureInvestment,
    ExpenseNature.other => l.expenseNatureOther,
    ExpenseNature.unclassified => l.expenseNatureUnclassified,
  };
  String _expenseStatus(ExpenseStatus status) => switch (status) {
    ExpenseStatus.all => l.expenseAll,
    ExpenseStatus.active => l.expenseStatusActive,
    ExpenseStatus.reversed => l.expenseReversed,
    ExpenseStatus.reversals => l.expenseRefunds,
  };

  Future<PdfContent> expenses(
    ExpenseRepository repo,
    ExpenseFilter filter,
    bool all,
  ) async {
    _checkpoint(AccessAction.exportBulkData);
    final chosen = all ? ExpenseFilter(currency: filter.currency) : filter;
    final rows = <List<Object>>[];
    int? before;
    while (true) {
      _checkpoint(AccessAction.exportBulkData);
      final page = await repo.history(before: before, filter: chosen);
      _checkpoint(AccessAction.exportBulkData);
      final visible = page.take(ExpenseRepository.pageSize);
      for (final e in visible) {
        _check(rows.length + 1);
        rows.add([
          '#${e.sequence}',
          date(e.recordedAt),
          e.description,
          e.category.name,
          _nature(e.nature),
          paymentKindLabel(l, e.payment),
          e.isReversal
              ? '${l.expenseReversal} #${e.originalSequence ?? '-'}'
              : e.reversed
              ? l.expenseReversed
              : l.expenseStatusActive,
          _optional(e.reference),
          DocumentValue(
            '${e.isReversal ? '+' : '-'} ${amount(e.amount)}',
            Money(
              e.isReversal ? e.amount.minorUnits : -e.amount.minorUnits,
              e.amount.currency,
            ),
          ),
        ]);
      }
      if (page.length <= ExpenseRepository.pageSize) {
        break;
      }
      before = visible.last.sequence;
    }
    _checkpoint(AccessAction.exportBulkData);
    final summary = await repo.summary(chosen);
    final category = chosen.categoryId == null
        ? l.expenseAll
        : (await repo.categories())
                  .where((c) => c.id == chosen.categoryId)
                  .firstOrNull
                  ?.name ??
              '${chosen.categoryId}';
    return PdfContent(
      l.expenseTitle,
      [
        _metrics(l.expenseNet, [
          [l.pdfRecordCount, rows.length],
          [l.expenseGross, amount(summary.gross)],
          [l.expenseRefunds, amount(summary.refunds)],
          [l.expenseNet, amount(summary.net)],
          [l.expenseCashGross, amount(summary.cashGross)],
        ]),
        PdfTableData(
          l.expenseMovements,
          [
            l.pdfNumber,
            l.expenseDate,
            l.expenseDescriptionShort,
            l.expenseCategory,
            l.expenseNature,
            l.expensePayment,
            l.expenseStatus,
            l.expenseReferenceShort,
            l.cashAmount,
          ],
          rows,
          weights: [.6, 1.2, 1.75, 1.05, 1.15, 1.1, 1.05, 1.05, 1.25],
          numeric: {8},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: [
        ...dates(chosen.fromUtcMs, chosen.untilUtcMs),
        '${l.expenseCurrency}: ${chosen.currency?.code ?? l.expenseAll}',
        '${l.expenseCategory}: $category',
        '${l.expensePayment}: ${chosen.payment == null ? l.expenseAll : paymentKindLabel(l, chosen.payment!)}',
        '${l.expenseStatus}: ${_expenseStatus(chosen.status)}',
        if (chosen.search.isNotEmpty) '${l.pdfSearch}: ${chosen.search}',
      ],
      notes: [l.reportExpenseScope],
    );
  }

  Future<PdfContent> cash(CashRepository repo, CashSession selected) async {
    _checkpoint(AccessAction.exportBulkData);
    // Closed sessions are immutable. Open sessions must be re-read.
    final current = selected.isOpen ? await repo.current() : selected;
    if (current == null || current.id != selected.id) {
      throw StateError('Cash session changed');
    }
    final rows = <List<Object>>[];
    int? before;
    while (true) {
      _checkpoint(AccessAction.exportBulkData);
      final page = await repo.movements(current, beforeId: before);
      _checkpoint(AccessAction.exportBulkData);
      final visible = page.take(CashRepository.pageSize);
      for (final m in visible) {
        _check(rows.length + 1);
        rows.add([
          '#${m.id}',
          date(m.recordedAt),
          m.kind == CashMovementKind.deposit ? l.cashDeposit : l.cashWithdrawal,
          m.reason,
          m.expenseSequence != null
              ? '${l.expenseCashOrigin} #${m.expenseSequence}'
              : m.saleReturnId != null
              ? '${l.returnCashOrigin} ${m.saleReturnId}'
              : '-',
          amount(m.amount),
        ]);
      }
      if (page.length <= CashRepository.pageSize) {
        break;
      }
      before = visible.last.id;
    }
    _checkpoint(AccessAction.exportBulkData);
    final payments = await repo.paymentBreakdown(current);
    return PdfContent(
      '${l.cashDetails} #${current.id}',
      [
        _metrics(l.cashTitle, [
          [l.cashOpening, amount(current.opening)],
          [l.cashSales, amount(current.cashSales)],
          [l.cashDeposit, amount(current.deposits)],
          [l.cashAllOutflows, amount(current.withdrawals)],
          [l.cashExpected, amount(current.expected)],
          if (current.counted != null) [l.cashCounted, amount(current.counted)],
          if (current.difference != null)
            [l.cashDifference, amount(current.difference)],
          [l.cashNonCash, amount(current.nonCashSales)],
          [l.cashCredit, amount(current.creditSales)],
          [l.reportSaleCount, current.saleCount],
        ]),
        _metrics(l.cashPaymentBreakdown, [
          for (final entry in payments.entries)
            [paymentKindLabel(l, entry.key), amount(entry.value)],
        ]),
        PdfTableData(
          l.cashMovements,
          [
            l.pdfNumber,
            l.inventoryDateTime,
            l.managementStatus,
            l.inventoryReason,
            l.pdfReference,
            l.cashAmount,
          ],
          rows,
          weights: [.65, 1.35, 1.1, 2.2, 1.5, 1.5],
          numeric: {5},
        ),
      ],
      landscape: true,
      scope: [
        current.isOpen ? l.cashOpen : l.cashClosed,
        '${l.expenseCurrency}: ${current.currency.code}',
        '${l.cashOpenedAt}: ${date(current.openedAt)}',
        if (current.closedAt != null)
          '${l.cashClosedAt}: ${date(current.closedAt!)}',
      ],
      notes: [
        if (current.closingNote?.isNotEmpty == true)
          '${l.cashClosingNote}: ${current.closingNote}',
        l.reportCashMovementHint,
      ],
    );
  }

  Future<PdfContent> business(
    BusinessReportRepository repo,
    Currency currency,
    HistoryDateBounds bounds,
    ReportTrend period,
  ) async {
    _checkpoint(AccessAction.exportBulkData);
    final request = ReportRequest(onCheck: _checkActive);
    final r = await repo.load(currency, bounds, request: request);
    final trend = await repo.trend(currency, period, request: request);
    _checkpoint(AccessAction.exportBulkData);
    return PdfContent(
      l.reportTitle,
      [
        _metrics(l.reportPeriodSummary, [
          ...salesMetrics(r.sales),
          [l.expenseNet, amount(r.expenses.total)],
          [l.reportOperatingResult, amount(r.operatingResult)],
        ]),
        _metrics(l.reportInventory, [
          [l.reportRetailValue, amount(r.inventory.retail)],
          [
            r.inventory.missingCosts == 0
                ? l.reportInventoryCost
                : l.reportPartialCostShort,
            amount(r.inventory.knownCost),
          ],
          [l.reportActiveProducts, r.inventory.products],
          [l.reportStockMissingCost, r.inventory.missingCosts],
          [l.reportArchivedStock, r.inventory.archivedWithStock],
          [l.reportUnavailableProducts, r.inventory.unavailableProducts],
        ]),
        _metrics(l.reportDebt, [
          for (final d in r.debts) ...[
            [l.customerOutstanding, amount(d.balance)],
            [
              '${l.reportDebtors} (${d.balance.currency.code})',
              '${d.debtors} / ${d.customers}',
            ],
          ],
        ]),
        _metrics(l.expenseTitle, [
          [l.expenseNatureOperating, amount(r.expenses.operating)],
          [l.expenseNatureInventory, amount(r.expenses.inventory)],
          [l.expenseNatureInvestment, amount(r.expenses.investment)],
          [l.expenseNatureOther, amount(r.expenses.other)],
          [l.expenseNatureUnclassified, amount(r.expenses.unclassified)],
          [l.reportUnclassifiedCount, r.expenses.unclassifiedCount],
        ]),
        _metrics(l.cashTitle, [
          [l.reportOpenCash, amount(r.cash.openExpected)],
          [l.reportCashSales, amount(r.cash.salesCash)],
          [l.reportCashDeposits, amount(r.cash.deposits)],
          [l.reportCashWithdrawals, amount(r.cash.withdrawals)],
          [l.reportCashRefunds, amount(r.cash.refunds)],
          [l.reportCashDifference, amount(r.cash.difference)],
          [l.reportCashClosures, r.cash.closedCount],
        ]),
        _metrics(l.reportPayments, [
          for (final p in r.sales.payments.entries)
            [paymentKindLabel(l, p.key), amount(p.value)],
        ]),
        _metrics(l.reportTopProducts, [
          for (final p in r.products) [p.name, amount(p.amount)],
        ]),
        _metrics(l.reportTopCategories, [
          for (final p in r.categories) [p.name, amount(p.amount)],
        ]),
        PdfTableData(
          '${l.reportTrend} - ${l.reportTrendScope}',
          [l.salesDateFilter, l.reportRevenue, l.expenseNet],
          [
            for (final b in trend)
              [
                (period == ReportTrend.allYears
                        ? DateFormat.y(locale)
                        : DateFormat('MMM yy', locale))
                    .format(b.start),
                amount(b.revenue),
                amount(b.expenses),
              ],
          ],
          weights: [1.5, 1.2, 1.2],
          numeric: {1, 2},
        ),
      ],
      scope: [
        currency.code,
        ...dates(bounds.fromUtcMs, bounds.untilUtcMs),
        '${l.reportCurrentSnapshot}: ${date(r.asOf.millisecondsSinceEpoch)}',
      ],
      trend: PdfTrendData(
        '${l.reportTrend} - ${l.pdfTrendRecent}',
        l.reportRevenueShort,
        l.expenseNet,
        [
          for (final b in trend)
            PdfTrendPoint(
              (period == ReportTrend.allYears
                      ? DateFormat.y(locale)
                      : DateFormat('MMM yy', locale))
                  .format(b.start),
              b.revenue.minorUnits,
              b.expenses.minorUnits,
              amount(b.revenue).label,
              amount(b.expenses).label,
            ),
        ],
      ),
      notes: [
        l.reportPeriodScope,
        l.reportCurrentScope,
        l.reportOperatingHint,
        l.reportCashMovementHint,
        if (r.sales.missingCosts > 0) l.reportProfitIncomplete,
        if (r.expenses.unclassifiedCount > 0) l.reportUnclassifiedHint,
      ],
    );
  }

  Future<PdfContent> inventoryHistory(
    InventoryHistoryRepository repo,
    bool all, {
    String? productId,
    String? productName,
    String search = '',
    InventoryMovementKind? kind,
    int? fromUtcMs,
    int? untilUtcMs,
  }) async {
    _checkpoint(AccessAction.exportBulkData);
    final term = all ? '' : search;
    final type = all ? null : kind;
    final from = all ? null : fromUtcMs;
    final until = all ? null : untilUtcMs;
    final rows = <List<Object>>[];
    int? before;
    while (true) {
      _checkpoint(AccessAction.exportBulkData);
      final page = await repo.history(
        productId: productId,
        search: term,
        kind: type,
        fromUtcMs: from,
        untilUtcMs: until,
        beforeId: before,
        limit: 100,
      );
      _checkpoint(AccessAction.exportBulkData);
      for (final movement in page) {
        _check(rows.length + 1);
        rows.add([
          '#${movement.id}',
          date(movement.recordedAtUtcMs),
          movement.productName,
          inventoryKindLabel(l, movement.kind),
          _qty(movement.previousSteps, movement.unit),
          _qty(movement.resultingSteps, movement.unit),
          movement.kind == InventoryMovementKind.baseline
              ? DocumentValue(l.pdfUnknown, null, unit: movement.unit)
              : _qty(movement.deltaSteps, movement.unit),
          _optional(movement.reason),
          _optional(movement.saleId),
        ]);
      }
      if (page.length < 100) {
        break;
      }
      before = page.last.id;
    }
    return PdfContent(
      l.inventoryHistory,
      [
        _metrics(l.inventoryHistory, [
          [l.pdfRecordCount, rows.length],
        ]),
        PdfTableData(
          l.inventoryHistory,
          [
            l.pdfNumber,
            l.inventoryDateTime,
            l.productName,
            l.inventoryMovementType,
            l.inventoryPrevious,
            l.inventoryResult,
            l.xlsxStockChange,
            l.inventoryReason,
            l.pdfSaleId,
          ],
          rows,
          weights: [.65, 1.4, 1.8, 1.15, 1, 1, 1, 1.7, 1.4],
          numeric: {4, 5, 6},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: [
        ...dates(from, until),
        if (productId != null) '${l.productName}: ${productName ?? productId}',
        if (term.isNotEmpty) '${l.pdfSearch}: $term',
        type == null ? l.inventoryAllTypes : inventoryKindLabel(l, type),
      ],
      notes: [l.xlsxBaselineNote],
    );
  }

  Future<PdfContent> customerAccount(
    CustomerRepository repo,
    Customer customer,
  ) async {
    _checkpoint(AccessAction.manageCustomers);
    final rows = <List<Object>>[];
    for (var offset = 0; ; offset += customerPageSize) {
      _checkpoint(AccessAction.manageCustomers);
      final page = await repo.history(customer.id, offset);
      _checkpoint(AccessAction.manageCustomers);
      for (final entry in page.take(customerPageSize)) {
        _check(rows.length + 1);
        rows.add([
          date(entry.createdAt.millisecondsSinceEpoch),
          entry.kind == AccountEntryKind.debt
              ? l.customerDebtEntry
              : l.customerRepaymentEntry,
          amount(entry.amount),
          amount(entry.balanceAfter),
          _optional(entry.note),
          _optional(entry.saleId),
        ]);
      }
      if (page.length <= customerPageSize) {
        break;
      }
    }
    return PdfContent(
      l.customerHistory,
      [
        _metrics(l.customerHistory, [
          [l.pdfRecordCount, rows.length],
        ]),
        PdfTableData(
          l.customerHistory,
          [
            l.inventoryDateTime,
            l.managementStatus,
            l.customerAmount,
            l.xlsxBalanceAfter,
            l.customerNote,
            l.pdfSaleId,
          ],
          rows,
          weights: [1.3, 1.2, 1.2, 1.2, 2, 1.4],
          numeric: {2, 3},
        ),
      ],
      xlsxListOnly: true,
      landscape: true,
      scope: ['${l.customersTitle}: ${customer.details.name}', l.salesAllDates],
      notes: [l.pdfPrivateDocument, l.xlsxAccountNote],
    );
  }
}
