part of 'document_sources.dart';

mixin _FinanceDocumentSources on _DocumentSourceContext {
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
}
