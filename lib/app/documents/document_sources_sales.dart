part of 'document_sources.dart';

mixin _SalesDocumentSources on _DocumentSourceContext {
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
}
