part of 'document_sources.dart';

mixin _CustomersDocumentSources on _DocumentSourceContext {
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
