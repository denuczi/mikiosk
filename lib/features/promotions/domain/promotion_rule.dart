import '../../../core/domain/money.dart';
import '../../sales/domain/draft_cart.dart';
import '../../sales/domain/price_calculation.dart';

/// Saved promotion definitions are independent of Flutter and storage.
/// A rule with no coupon code is automatic; coupon rules require explicit entry.
enum PromotionScope { order, category, product }

enum PromotionKind { percentage, fixed }

enum PromotionFailure {
  invalidName,
  invalidCode,
  duplicateCode,
  invalidTarget,
  invalidValue,
  invalidDates,
  staleRecord,
}

final class PromotionException implements Exception {
  const PromotionException(this.reason);
  final PromotionFailure reason;
}

final class PromotionRule {
  const PromotionRule({
    required this.id,
    required this.name,
    required this.scope,
    required this.kind,
    required this.value,
    required this.currency,
    required this.minimumSubtotalMinor,
    required this.active,
    required this.rowVersion,
    this.targetId,
    this.code,
    this.startsAtUtcMs,
    this.endsAtUtcMs,
  });

  final String id;
  final String name;
  final PromotionScope scope;
  final String? targetId;
  final PromotionKind kind;

  /// Basis points for percentages, or currency minor units for fixed amounts.
  final int value;
  final Currency currency;
  final int minimumSubtotalMinor;
  final bool active;
  final String? code;
  final int? startsAtUtcMs;
  final int? endsAtUtcMs;
  final int rowVersion;

  bool get isCoupon => code != null;
}

final class PromotionInput {
  const PromotionInput({
    required this.name,
    required this.scope,
    required this.kind,
    required this.value,
    this.targetId,
    this.code,
    this.minimumSubtotalMinor = 0,
    this.startsAtUtcMs,
    this.endsAtUtcMs,
    this.active = true,
  });

  final String name;
  final PromotionScope scope;
  final String? targetId;
  final PromotionKind kind;

  /// Basis points for percentage, exact minor units for fixed.
  final int value;
  final String? code;
  final int minimumSubtotalMinor;
  final int? startsAtUtcMs;
  final int? endsAtUtcMs;
  final bool active;
}

/// A quote remains non-fiscal and is never a completed sale or payment.
final class PromotionQuote {
  const PromotionQuote({
    required this.discount,
    required this.total,
    this.rule,
  });

  final Money discount;
  final Money total;
  final PromotionRule? rule;
}

/// A deterministic non-stacking policy: one promotion per draft.
/// Explicit coupons replace automatic promotions, never combine with them.
abstract final class PromotionEngine {
  static PromotionQuote quote(
    DraftCart cart,
    Iterable<PromotionRule> rules, {
    required int nowUtcMs,
    String? couponCode,
  }) {
    final afterManual = cart.priceBreakdown.total;
    final normalizedCode = couponCode?.trim().toUpperCase();
    PromotionRule? chosen;
    Money largest = Money(0, cart.currency);
    for (final rule in rules) {
      if (!rule.active ||
          rule.currency != cart.currency ||
          rule.value <= 0 ||
          (rule.kind == PromotionKind.percentage && rule.value > 10000) ||
          rule.minimumSubtotalMinor < 0 ||
          (rule.startsAtUtcMs != null && nowUtcMs < rule.startsAtUtcMs!) ||
          (rule.endsAtUtcMs != null && nowUtcMs >= rule.endsAtUtcMs!) ||
          cart.subtotal.minorUnits < rule.minimumSubtotalMinor) {
        continue;
      }
      if (normalizedCode == null || normalizedCode.isEmpty) {
        if (rule.isCoupon) {
          continue;
        }
      } else if (rule.code?.toUpperCase() != normalizedCode) {
        continue;
      }
      // Scope discounts must use the amount remaining after *both* manual
      // line and order discounts. Otherwise a 100% product promotion could
      // discount money already removed by the order-level manual discount.
      var eligible = Money(0, cart.currency);
      if (rule.scope == PromotionScope.order) {
        eligible = afterManual;
      } else {
        for (final line in cart.lines.values) {
          if ((rule.scope == PromotionScope.category &&
                  line.categoryId == rule.targetId) ||
              (rule.scope == PromotionScope.product &&
                  line.productId == rule.targetId)) {
            eligible =
                eligible +
                line.net -
                PricingMath.percentage(line.net, cart.orderDiscount);
          }
        }
        // Per-line rounding may differ by one minor unit from the single
        // order-level discount rounding. Never exceed the draft total.
        if (eligible.minorUnits > afterManual.minorUnits) {
          eligible = afterManual;
        }
      }
      if (eligible.minorUnits == 0) {
        continue;
      }
      final candidate = rule.kind == PromotionKind.percentage
          ? PricingMath.percentage(eligible, DiscountRate(rule.value))
          : Money(rule.value, cart.currency);
      final capped = candidate.minorUnits > eligible.minorUnits
          ? eligible
          : candidate;
      final discount = capped.minorUnits > afterManual.minorUnits
          ? afterManual
          : capped;
      if (discount.minorUnits > largest.minorUnits ||
          (discount.minorUnits == largest.minorUnits &&
              discount.minorUnits > 0 &&
              (chosen == null || rule.id.compareTo(chosen.id) < 0))) {
        largest = discount;
        chosen = rule;
      }
    }
    return PromotionQuote(
      discount: largest,
      total: afterManual - largest,
      rule: chosen,
    );
  }
}

/// Reject malformed persisted rules before they can affect cart arithmetic.
PromotionRule validatePromotion(
  PromotionInput input, {
  required String id,
  required Currency currency,
  required int rowVersion,
}) {
  final name = input.name.trim();
  if (name.isEmpty ||
      name.length > 120 ||
      RegExp(r'[\x00-\x1f\x7f]').hasMatch(name)) {
    throw const PromotionException(PromotionFailure.invalidName);
  }
  final code = input.code?.trim().toUpperCase();
  if (code != null &&
      code.isNotEmpty &&
      !RegExp(r'^[A-Z0-9_-]{4,32}$').hasMatch(code)) {
    throw const PromotionException(PromotionFailure.invalidCode);
  }
  if (input.scope == PromotionScope.order && input.targetId != null ||
      input.scope != PromotionScope.order &&
          (input.targetId == null || input.targetId!.trim().isEmpty)) {
    throw const PromotionException(PromotionFailure.invalidTarget);
  }
  if (input.kind == PromotionKind.percentage &&
          (input.value <= 0 || input.value > 10000) ||
      input.kind == PromotionKind.fixed &&
          (input.value <= 0 || input.value > 9223372036854775807)) {
    throw const PromotionException(PromotionFailure.invalidValue);
  }
  if (input.minimumSubtotalMinor < 0 ||
      input.minimumSubtotalMinor > 9223372036854775807) {
    throw const PromotionException(PromotionFailure.invalidValue);
  }
  if (input.startsAtUtcMs != null &&
      input.endsAtUtcMs != null &&
      input.startsAtUtcMs! >= input.endsAtUtcMs!) {
    throw const PromotionException(PromotionFailure.invalidDates);
  }
  return PromotionRule(
    id: id,
    name: name,
    scope: input.scope,
    targetId: input.targetId,
    kind: input.kind,
    value: input.value,
    currency: currency,
    minimumSubtotalMinor: input.minimumSubtotalMinor,
    active: input.active,
    code: code == null || code.isEmpty ? null : code,
    startsAtUtcMs: input.startsAtUtcMs,
    endsAtUtcMs: input.endsAtUtcMs,
    rowVersion: rowVersion,
  );
}
