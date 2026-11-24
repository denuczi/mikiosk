import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import 'price_calculation.dart';
import 'sale_quote.dart';

/// Commercial gross profit, excluding included and added sales taxes.
/// Never infer acquisition costs from today's catalog or use zero for missing data.
final class SaleProfitability {
  SaleProfitability.of(SaleQuote quote)
    : netRevenue =
          quote.header.total -
          quote.header.includedTax -
          quote.header.addedTax {
    var total = Money(0, netRevenue.currency);
    var overflow = false;
    var missing = 0;
    for (final line in quote.lines) {
      final unitCost = line.unitCost;
      if (unitCost == null) {
        missing++;
        continue;
      }
      if (!overflow) {
        try {
          total =
              total +
              PricingMath.extendedPrice(
                unitCost,
                ExactQuantity(line.quantity, line.unit),
              );
        } on RangeError {
          overflow = true;
        }
      }
    }
    missingCostLines = missing;
    exceedsRange = overflow;
    costOfGoods = missing == 0 && !overflow ? total : null;
    grossProfit = costOfGoods == null ? null : netRevenue - total;
  }

  final Money netRevenue;
  late final int missingCostLines;
  late final bool exceedsRange;
  late final Money? costOfGoods;
  late final Money? grossProfit;
}
