import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../regional/domain/country_pack.dart';
import '../../settings/domain/store_configuration.dart';
import '../../taxes/domain/tax_preview.dart';
import '../../taxes/domain/tax_rule.dart';
import 'price_calculation.dart';
import 'saved_draft.dart';

enum CheckoutFailure {
  pendingReturn,
  cashSessionRequired,
  cashSessionCapacity,
  storeMismatch,
  noActiveDraft,
  staleQuote,
  alreadyFinalized,
  unsupportedCashRounding,
  unavailableProduct,
  insufficientStock,
  invalidPage,
  pendingCheckout,
  invalidCheckoutProgress,
  checkoutNotFound,
}

final class CheckoutException implements Exception {
  const CheckoutException(this.reason);
  final CheckoutFailure reason;
}

/// Immutable commercial metadata, independent of mutable catalog/rule rows.
typedef SaleQuoteHeader = ({
  String draftId,
  int draftVersion,
  String storeId,
  String deviceId,
  String packId,
  int packVersion,
  Currency currency,
  int orderDiscountBasisPoints,
  Money subtotal,
  Money lineDiscount,
  Money orderDiscount,
  Money promotionDiscount,
  Money includedTax,
  Money addedTax,
  Money total,
  String? promotionId,
  String? promotionName,
  String? couponCode,
});

/// Allocations are retained per product for future partial reversals.
typedef SaleLineSnapshot = ({
  String productId,
  String name,
  String? categoryId,
  QuantityUnit unit,
  int quantity,
  Money unitPrice,
  Money? unitCost,
  Money gross,
  int lineDiscountBasisPoints,
  Money lineDiscount,
  Money orderDiscount,
  Money promotionDiscount,
  String? taxId,
  String? taxName,
  TaxMode? taxMode,
  int? taxRateBasisPoints,
  Money tax,
  Money total,
});

final class SaleQuote {
  SaleQuote({required this.header, required Iterable<SaleLineSnapshot> lines})
    : lines = List.unmodifiable(lines) {
    _validate();
  }

  void _validate() {
    final currency = header.currency;
    if (lines.isEmpty || lines.length > 10000 || header.draftVersion < 1) {
      throw const FormatException('Invalid sale snapshot');
    }
    var gross = Money(0, currency);
    var lineDiscount = Money(0, currency);
    var orderDiscount = Money(0, currency);
    var promotionDiscount = Money(0, currency);
    var included = Money(0, currency);
    var added = Money(0, currency);
    var total = Money(0, currency);
    final ids = <String>{};
    for (final line in lines) {
      final quantity = ExactQuantity(line.quantity, line.unit);
      final cost = line.unitCost;
      if (cost != null && (cost.currency != currency || cost.minorUnits < 0)) {
        throw const FormatException('Invalid sale cost snapshot');
      }
      if (line.productId.isEmpty ||
          !ids.add(line.productId) ||
          line.unitPrice.currency != currency ||
          line.gross != PricingMath.extendedPrice(line.unitPrice, quantity) ||
          line.lineDiscount !=
              PricingMath.percentage(
                line.gross,
                DiscountRate(line.lineDiscountBasisPoints),
              ) ||
          line.orderDiscount.minorUnits < 0 ||
          line.promotionDiscount.minorUnits < 0) {
        throw const FormatException('Invalid sale line snapshot');
      }
      final net =
          line.gross -
          line.lineDiscount -
          line.orderDiscount -
          line.promotionDiscount;
      if (net.minorUnits < 0) {
        throw const FormatException('Sale line discounts exceed its value');
      }
      if (line.taxMode == null) {
        if (line.taxId != null ||
            line.taxName != null ||
            line.taxRateBasisPoints != null ||
            line.tax != Money(0, currency)) {
          throw const FormatException('Unexpected sale line tax');
        }
      } else {
        final rate = line.taxRateBasisPoints;
        if (line.taxId == null ||
            line.taxName == null ||
            rate == null ||
            rate < 0 ||
            rate > 10000 ||
            line.tax !=
                PricingMath.tax(
                  net,
                  rateBasisPoints: rate,
                  treatment: line.taxMode == TaxMode.added
                      ? TaxTreatment.added
                      : TaxTreatment.included,
                ).tax) {
          throw const FormatException('Invalid sale line tax');
        }
      }
      final lineTotal =
          net + (line.taxMode == TaxMode.added ? line.tax : Money(0, currency));
      if (line.total != lineTotal) {
        throw const FormatException('Invalid sale line total');
      }
      gross = gross + line.gross;
      lineDiscount = lineDiscount + line.lineDiscount;
      orderDiscount = orderDiscount + line.orderDiscount;
      promotionDiscount = promotionDiscount + line.promotionDiscount;
      if (line.taxMode == TaxMode.included) {
        included = included + line.tax;
      }
      if (line.taxMode == TaxMode.added) {
        added = added + line.tax;
      }
      total = total + line.total;
    }
    if (gross != header.subtotal ||
        lineDiscount != header.lineDiscount ||
        orderDiscount != header.orderDiscount ||
        orderDiscount !=
            PricingMath.percentage(
              gross - lineDiscount,
              DiscountRate(header.orderDiscountBasisPoints),
            ) ||
        promotionDiscount != header.promotionDiscount ||
        included != header.includedTax ||
        added != header.addedTax ||
        total != header.total) {
      throw const FormatException('Sale snapshot totals do not reconcile');
    }
  }

  final SaleQuoteHeader header;
  final List<SaleLineSnapshot> lines;

  bool get hasManualDiscounts =>
      header.orderDiscountBasisPoints != 0 ||
      lines.any((line) => line.lineDiscountBasisPoints != 0);

  bool matches(SaleQuote other) =>
      header == other.header && sameSnapshots(lines, other.lines);
}

/// Record equality is structural; list ordering is deliberately stable.
bool sameSnapshots<T>(List<T> first, List<T> second) {
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}

abstract final class SaleQuoteEngine {
  static SaleQuote quote({
    required SavedDraft draft,
    required StoreConfiguration store,
    required CountryPack pack,
    required Iterable<PromotionRule> promotions,
    required Iterable<TaxRule> taxes,
    required int nowUtcMs,
    Map<String, Money> unitCosts = const {},
  }) {
    if (draft.storeId != store.id ||
        store.currencyCode != pack.currency.code ||
        store.countryPackId != pack.id ||
        store.countryPackVersion != pack.version ||
        draft.cart.currency != pack.currency ||
        pack.fiscalMode != 'non_fiscal') {
      throw const CheckoutException(CheckoutFailure.storeMismatch);
    }
    if (draft.status != DraftStatus.active ||
        draft.rowVersion < 1 ||
        draft.cart.isEmpty) {
      throw const CheckoutException(CheckoutFailure.noActiveDraft);
    }
    // Fail closed until an explicit, region-specific cash rounding policy is
    // implemented for split payments. Never silently round electronic payments.
    if (pack.cashRoundingMinorUnits != 1) {
      throw const CheckoutException(CheckoutFailure.unsupportedCashRounding);
    }
    final cart = draft.cart;
    final manual = cart.priceBreakdown;
    final promotion = PromotionEngine.quote(
      cart,
      promotions,
      couponCode: draft.couponCode,
      nowUtcMs: nowUtcMs,
    );
    final tax = TaxPreviewEngine.quote(cart, promotion, taxes);
    return SaleQuote(
      header: (
        draftId: draft.id,
        draftVersion: draft.rowVersion,
        storeId: store.id,
        deviceId: store.deviceId,
        packId: pack.id,
        packVersion: pack.version,
        currency: cart.currency,
        orderDiscountBasisPoints: cart.orderDiscount.basisPoints,
        subtotal: manual.subtotal,
        lineDiscount: manual.lineDiscount,
        orderDiscount: manual.orderDiscount,
        promotionDiscount: promotion.discount,
        includedTax: tax.included,
        addedTax: tax.added,
        total: tax.total,
        promotionId: promotion.rule?.id,
        promotionName: promotion.rule?.name,
        couponCode: draft.couponCode,
      ),
      lines: [
        for (final allocation in tax.allocations)
          (
            productId: allocation.line.productId,
            name: allocation.line.name,
            categoryId: allocation.line.categoryId,
            unit: allocation.line.unit,
            quantity: allocation.line.quantity,
            unitPrice: allocation.line.unitPrice,
            unitCost: unitCosts[allocation.line.productId],
            gross: allocation.line.gross,
            lineDiscountBasisPoints: allocation.line.discount.basisPoints,
            lineDiscount: allocation.line.discountAmount,
            orderDiscount: allocation.orderDiscount,
            promotionDiscount: allocation.promotionDiscount,
            taxId: allocation.rule?.id,
            taxName: allocation.rule?.name,
            taxMode: allocation.rule?.mode,
            taxRateBasisPoints: allocation.rule?.rateBasisPoints,
            tax: allocation.tax,
            total:
                allocation.line.net -
                allocation.orderDiscount -
                allocation.promotionDiscount +
                (allocation.rule?.mode == TaxMode.added
                    ? allocation.tax
                    : Money(0, cart.currency)),
          ),
      ],
    );
  }
}
