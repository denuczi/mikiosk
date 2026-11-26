import '../../../access/domain/access_policy.dart';
import '../../../../app/documents/pdf_export_button.dart';
import '../../../../app/documents/receipt_actions.dart';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../taxes/domain/tax_rule.dart';
import '../../../taxes/domain/tax_rate_label.dart';
import '../../domain/sale_quote.dart';
import '../../domain/sale_profitability.dart';
import '../../domain/sale_payments.dart';
import '../../domain/sales_repository.dart';
import 'payment_kind_label.dart';
import '../../domain/sale_return.dart';
import 'sale_return_section.dart';

/// Loads only the selected immutable sale. Large item lists are built lazily.
final class SaleDetailDialog extends StatefulWidget {
  const SaleDetailDialog({
    required this.repository,
    required this.storeId,
    required this.saleId,
    this.returns,
    this.showProfitability = true,
    this.onOpenCash,
    this.onOpenSettings,
    this.onOpenPos,
    super.key,
  });
  final SalesRepository repository;
  final String storeId;
  final String saleId;
  final SaleReturnRepository? returns;
  final bool showProfitability;
  final VoidCallback? onOpenCash, onOpenSettings, onOpenPos;

  @override
  State<SaleDetailDialog> createState() => _SaleDetailDialogState();
}

final class _SaleDetailDialogState extends State<SaleDetailDialog> {
  late Future<RecordedSale?> _sale = widget.repository.find(
    widget.storeId,
    widget.saleId,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.salesDetail),
      content: SizedBox(
        width: 700,
        height: 520,
        child: FutureBuilder<RecordedSale?>(
          future: _sale,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final sale = snapshot.data;
            if (sale == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.salesLoadFailed),
                    TextButton(
                      onPressed: () => setState(
                        () => _sale = widget.repository.find(
                          widget.storeId,
                          widget.saleId,
                        ),
                      ),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              );
            }
            return ListView.builder(
              itemCount:
                  sale.quote.lines.length +
                  2 +
                  (widget.returns == null ? 0 : 1),
              itemBuilder: (context, index) {
                if (index == 0) return _SaleHeader(sale: sale);
                if (widget.returns != null && index == 1) {
                  return SaleReturnSection(
                    repository: widget.returns!,
                    saleId: sale.id,
                    onOpenCash: widget.onOpenCash,
                    onOpenSettings: widget.onOpenSettings,
                    onOpenPos: widget.onOpenPos,
                  );
                }
                final offset = widget.returns == null ? 1 : 2;
                if (index == sale.quote.lines.length + offset) {
                  return _Settlement(
                    sale: sale,
                    showProfitability: widget.showProfitability,
                  );
                }
                final line = _Line(
                  line: sale.quote.lines[index - offset],
                  showCost: widget.showProfitability,
                );
                if (index == offset) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      Text(
                        l10n.salesItems,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      line,
                    ],
                  );
                }
                return line;
              },
            );
          },
        ),
      ),
      actions: [
        SaleReceiptButton(load: () => _sale),
        PdfExportButton(
          action: AccessAction.printReceipt,
          load: (sources, _, _) => sources.sale(
            widget.repository,
            widget.returns,
            widget.storeId,
            widget.saleId,
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

final class _SaleHeader extends StatelessWidget {
  const _SaleHeader({required this.sale});
  final RecordedSale sale;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final header = sale.quote.header;
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_jms();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          date.format(
            DateTime.fromMillisecondsSinceEpoch(
              sale.finalizedAtUtcMs,
              isUtc: true,
            ).toLocal(),
          ),
          style: theme.textTheme.bodyMedium,
        ),
        SelectableText(sale.id, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Text(sale.customer?.name ?? l10n.salesNoCustomer),
        if (sale.recordedBy case final name?) ...[
          const SizedBox(height: 6),
          Text(
            '${l10n.accessRecordedBy}: $name',
            style: theme.textTheme.bodyMedium,
          ),
        ],
        const SizedBox(height: 12),
        Text(
          '${l10n.returnOriginalTotal} · ${header.currency.code}',
          textAlign: TextAlign.center,
        ),
        Text(
          money.formatWithCode(header.total),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

final class _Line extends StatelessWidget {
  const _Line({required this.line, required this.showCost});
  final bool showCost;
  final SaleLineSnapshot line;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final theme = Theme.of(context);
    final quantity = ExactQuantity(
      line.quantity,
      line.unit,
    ).toDecimalString().replaceAll('.', money.decimalSeparator);
    final unit = line.unit == QuantityUnit.each
        ? l10n.unitEach
        : line.unit.symbol;
    final discount =
        line.lineDiscount + line.orderDiscount + line.promotionDiscount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(line.name, style: theme.textTheme.titleSmall),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  money.formatWithCode(line.total),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Text('$quantity $unit × ${money.formatWithCode(line.unitPrice)}'),
          if (showCost)
            if (line.unitCost case final cost?)
              _Amount(label: l10n.productCost, value: cost),
          if (discount.minorUnits > 0)
            _Amount(label: l10n.totalDiscount, value: discount.times(-1)),
          if (line.taxMode != null && line.tax.minorUnits != 0)
            _Amount(
              label:
                  '${line.taxName} ${TaxRateLabel.format(line.taxRateBasisPoints!, money.decimalSeparator)}% (${line.taxMode == TaxMode.included ? l10n.taxIncluded : l10n.taxAdded})',
              value: line.tax,
            ),
          const Divider(),
        ],
      ),
    );
  }
}

final class _Settlement extends StatelessWidget {
  const _Settlement({required this.sale, required this.showProfitability});
  final bool showProfitability;
  final RecordedSale sale;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final header = sale.quote.header;
    // Keep payment rows separate: summing tendered cash with other tenders
    // could overflow even when applied amounts reconcile to a valid total.
    final paid =
        header.total - (sale.customer?.credit ?? Money(0, header.currency));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.salesBreakdown,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        _Amount(label: l10n.subtotal, value: header.subtotal),
        if (header.lineDiscount.minorUnits != 0)
          _Amount(
            label: l10n.salesLineDiscount,
            value: header.lineDiscount.times(-1),
          ),
        if (header.orderDiscount.minorUnits != 0)
          _Amount(
            label: l10n.orderDiscount,
            value: header.orderDiscount.times(-1),
          ),
        if (header.promotionDiscount.minorUnits != 0) ...[
          _Amount(
            label: l10n.salesPromotionDiscount,
            value: header.promotionDiscount.times(-1),
          ),
          if (header.promotionName != null) Text(header.promotionName!),
          if (header.couponCode != null)
            Text('${l10n.salesCoupon}: ${header.couponCode}'),
        ],
        if (header.includedTax.minorUnits != 0)
          _Amount(label: l10n.salesTaxIncluded, value: header.includedTax),
        if (header.addedTax.minorUnits != 0)
          _Amount(label: l10n.salesTaxAdded, value: header.addedTax),
        const Divider(),
        _Amount(label: l10n.salesTotal, value: header.total, emphasis: true),
        const SizedBox(height: 20),
        Text(
          l10n.salesPayments,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (final payment in sale.payments) ...[
          _Amount(
            label: paymentKindLabel(l10n, payment.kind),
            value: payment.applied,
          ),
          if (payment.kind == PaymentKind.cash) ...[
            _Amount(label: l10n.paymentReceived, value: payment.received),
            _Amount(label: l10n.paymentChange, value: payment.change),
          ],
          if (payment.reference != null) SelectableText(payment.reference!),
          const Divider(),
        ],
        _Amount(label: l10n.salesPaid, value: paid, emphasis: true),
        if (sale.customer != null && sale.customer!.credit.minorUnits > 0)
          _Amount(
            label: l10n.salesOriginalCredit,
            value: sale.customer!.credit,
            emphasis: true,
          ),
        if (showProfitability) ...[
          const SizedBox(height: 24),
          _Profitability(sale: sale),
        ],
      ],
    );
  }
}

final class _Profitability extends StatelessWidget {
  const _Profitability({required this.sale});

  final RecordedSale sale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final result = SaleProfitability.of(sale.quote);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.returnOriginalProfit,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _Amount(label: l10n.saleNetRevenue, value: result.netRevenue),
            if (result.costOfGoods case final cost?) ...[
              _Amount(label: l10n.saleCostOfGoods, value: cost),
              const Divider(),
              _Amount(
                label: l10n.saleGrossProfit,
                value: result.grossProfit!,
                emphasis: true,
              ),
              Text(l10n.saleGrossProfitHelp, style: theme.textTheme.bodySmall),
            ] else
              Text(
                result.exceedsRange
                    ? l10n.saleCostRangeExceeded
                    : l10n.saleCostIncomplete,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

final class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.value,
    this.emphasis = false,
  });
  final String label;
  final Money value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasis
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: Text(label, style: style)),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              MoneyDisplay.of(context).formatWithCode(value),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
