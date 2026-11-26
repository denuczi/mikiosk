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

part 'document_sources_catalog.dart';
part 'document_sources_customers.dart';
part 'document_sources_sales.dart';
part 'document_sources_finance.dart';

/// Query adapters use the same filters and domain objects as the workspaces.
/// The caller holds a single read transaction until the snapshot is complete.
abstract class _DocumentSourceContext {
  _DocumentSourceContext(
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
}

/// Stable facade for the export pipeline. All source families share the same
/// transaction, authorization context and cancellation checkpoint.
final class DocumentSources extends _DocumentSourceContext
    with
        _CatalogDocumentSources,
        _CustomersDocumentSources,
        _SalesDocumentSources,
        _FinanceDocumentSources {
  DocumentSources(
    super.db,
    super.l,
    super.display,
    super.locale, {
    required super.access,
    super.checkActive,
  });
}
