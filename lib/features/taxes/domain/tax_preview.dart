import '../../../core/domain/money.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../sales/domain/draft_cart.dart';
import '../../sales/domain/price_calculation.dart';
import 'tax_rule.dart';

/// Why a configured rule cannot produce a trustworthy, non-fiscal preview.
enum TaxPreviewFailure { overlappingRules, invalidRule, inconsistentDiscount }

final class TaxPreviewException implements Exception {
  const TaxPreviewException(this.reason);

  final TaxPreviewFailure reason;
}

/// Tax amounts for a single saved rule, aggregated across eligible lines.
final class TaxPreviewLine {
  const TaxPreviewLine({required this.rule, required this.amount});

  final TaxRule rule;
  final Money amount;
}

/// Exact allocations used by both the draft preview and the sale snapshot.
/// Included tax is already part of the amount after discounts.
typedef TaxLineAllocation = ({
  DraftCartLine line,
  Money orderDiscount,
  Money promotionDiscount,
  TaxRule? rule,
  Money tax,
});

/// A read-only quote, not a fiscal receipt or a committed sale.
/// Included taxes are disclosed, but only added taxes increase the total.
final class TaxPreviewQuote {
  const TaxPreviewQuote({
    required this.included,
    required this.added,
    required this.total,
    required this.lines,
    required this.allocations,
  });

  final Money included;
  final Money added;
  final Money total;
  final List<TaxPreviewLine> lines;
  final List<TaxLineAllocation> allocations;

  bool get hasRules => lines.isNotEmpty;
}

/// Deterministic preview: one rule per cart line, most-specific scope wins.
/// Two matching rules with the same specificity are rejected instead of
/// silently stacking or arbitrarily omitting a tax.
abstract final class TaxPreviewEngine {
  static TaxPreviewQuote quote(
    DraftCart cart,
    PromotionQuote promotion,
    Iterable<TaxRule> rules,
  ) {
    final currency = cart.currency;
    final manual = cart.priceBreakdown;
    if (promotion.total.currency != currency ||
        promotion.discount.currency != currency ||
        promotion.discount.minorUnits < 0 ||
        promotion.discount.minorUnits > manual.total.minorUnits ||
        promotion.total != manual.total - promotion.discount ||
        (promotion.rule == null && promotion.discount.minorUnits != 0)) {
      throw const TaxPreviewException(TaxPreviewFailure.inconsistentDiscount);
    }

    final lines = cart.lines.values.toList(growable: false)
      ..sort((a, b) => a.productId.compareTo(b.productId));
    final activeRules = rules
        .where((rule) => rule.active)
        .toList(growable: false);
    for (final rule in activeRules) {
      if (rule.rateBasisPoints < 0 ||
          rule.rateBasisPoints > 10000 ||
          (rule.scope == TaxScope.order && rule.targetId != null) ||
          (rule.scope != TaxScope.order &&
              (rule.targetId == null || rule.targetId!.isEmpty))) {
        throw const TaxPreviewException(TaxPreviewFailure.invalidRule);
      }
    }

    final net = [for (final line in lines) line.net.minorUnits];
    final orderAdjustments = _allocate(manual.orderDiscount.minorUnits, net);
    final afterOrder = [
      for (var index = 0; index < lines.length; index++)
        net[index] - orderAdjustments[index],
    ];
    final selectedPromotion = promotion.rule;
    final eligible = [
      for (var index = 0; index < lines.length; index++)
        selectedPromotion == null ||
                !_promotionMatches(selectedPromotion, lines[index])
            ? 0
            : afterOrder[index],
    ];
    final promotionAdjustments = _allocate(
      promotion.discount.minorUnits,
      eligible,
    );
    final afterAll = [
      for (var index = 0; index < lines.length; index++)
        afterOrder[index] - promotionAdjustments[index],
    ];
    final afterAllSum = afterAll.fold<BigInt>(
      BigInt.zero,
      (sum, value) => sum + BigInt.from(value),
    );
    if (afterAllSum != BigInt.from(promotion.total.minorUnits)) {
      throw const TaxPreviewException(TaxPreviewFailure.inconsistentDiscount);
    }

    var included = Money(0, currency);
    var added = Money(0, currency);
    final totals = <String, TaxPreviewLine>{};
    final allocations = <TaxLineAllocation>[];
    for (var index = 0; index < lines.length; index++) {
      final rule = _resolve(activeRules, lines[index]);
      if (rule == null) {
        allocations.add((
          line: lines[index],
          orderDiscount: Money(orderAdjustments[index], currency),
          promotionDiscount: Money(promotionAdjustments[index], currency),
          rule: null,
          tax: Money(0, currency),
        ));
        continue;
      }
      final treatment = rule.mode == TaxMode.included
          ? TaxTreatment.included
          : TaxTreatment.added;
      final tax = PricingMath.tax(
        Money(afterAll[index], currency),
        rateBasisPoints: rule.rateBasisPoints,
        treatment: treatment,
      ).tax;
      allocations.add((
        line: lines[index],
        orderDiscount: Money(orderAdjustments[index], currency),
        promotionDiscount: Money(promotionAdjustments[index], currency),
        rule: rule,
        tax: tax,
      ));
      if (rule.mode == TaxMode.included) {
        included = included + tax;
      } else {
        added = added + tax;
      }
      final existing = totals[rule.id];
      totals[rule.id] = TaxPreviewLine(
        rule: rule,
        amount: (existing?.amount ?? Money(0, currency)) + tax,
      );
    }
    final breakdown = totals.values.toList(growable: false)
      ..sort((a, b) => a.rule.id.compareTo(b.rule.id));
    return TaxPreviewQuote(
      included: included,
      added: added,
      total: promotion.total + added,
      lines: List.unmodifiable(breakdown),
      allocations: List.unmodifiable(allocations),
    );
  }

  static bool _promotionMatches(PromotionRule rule, DraftCartLine line) {
    return switch (rule.scope) {
      PromotionScope.order => true,
      PromotionScope.category => line.categoryId == rule.targetId,
      PromotionScope.product => line.productId == rule.targetId,
    };
  }

  static TaxRule? _resolve(List<TaxRule> rules, DraftCartLine line) {
    TaxRule? winner;
    var priority = 0;
    for (final rule in rules) {
      final current = switch (rule.scope) {
        TaxScope.order => 1,
        TaxScope.category =>
          line.categoryId != null && line.categoryId == rule.targetId ? 2 : 0,
        TaxScope.product => line.productId == rule.targetId ? 3 : 0,
      };
      if (current > priority) {
        winner = rule;
        priority = current;
      } else if (current != 0 && current == priority) {
        throw const TaxPreviewException(TaxPreviewFailure.overlappingRules);
      }
    }
    return winner;
  }

  /// Largest-remainder distribution preserves the *exact* invoice-level
  /// discount. Entries are already ordered by product ID for stable ties.
  static List<int> _allocate(int total, List<int> weights) {
    if (total < 0 || weights.any((value) => value < 0)) {
      throw const TaxPreviewException(TaxPreviewFailure.inconsistentDiscount);
    }
    final available = weights.fold<BigInt>(
      BigInt.zero,
      (sum, value) => sum + BigInt.from(value),
    );
    if (BigInt.from(total) > available) {
      throw const TaxPreviewException(TaxPreviewFailure.inconsistentDiscount);
    }
    if (available == BigInt.zero) {
      return List<int>.filled(weights.length, 0);
    }
    final base = <int>[];
    final remainders = <BigInt>[];
    var assigned = 0;
    for (final value in weights) {
      final product = BigInt.from(total) * BigInt.from(value);
      final share = product ~/ available;
      base.add(share.toInt());
      remainders.add(product.remainder(available));
      assigned += share.toInt();
    }
    final indices = List<int>.generate(weights.length, (i) => i)
      ..sort((a, b) {
        final difference = remainders[b].compareTo(remainders[a]);
        return difference != 0 ? difference : a.compareTo(b);
      });
    for (var index = 0; index < total - assigned; index++) {
      base[indices[index]]++;
    }
    return base;
  }
}
