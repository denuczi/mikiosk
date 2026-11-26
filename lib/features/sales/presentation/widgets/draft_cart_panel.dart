import 'package:material_ui/material_ui.dart';

import '../../../../core/presentation/money_display.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/draft_cart.dart';
import '../../../promotions/domain/promotion_rule.dart';
import '../../../taxes/domain/tax_preview.dart';
import '../../../taxes/domain/tax_rule.dart';
import '../../../taxes/domain/tax_rate_label.dart';

/// A compact, scroll-safe draft cart for both the desktop dock and bottom sheet.
///
/// Base amounts come from [DraftCart.priceBreakdown], and the final estimate
/// comes from a pure tax-preview engine. This widget never persists sales.
final class DraftCartPanel extends StatelessWidget {
  const DraftCartPanel({
    required this.cart,
    required this.onQuantityChanged,
    required this.onLineEdit,
    required this.onOrderDiscountEdit,
    this.onRemoveManualDiscounts,
    required this.onClear,
    required this.showClose,
    this.onSave,
    this.busy = false,
    this.promotionRules = const <PromotionRule>[],
    this.taxRules = const <TaxRule>[],
    this.taxRulesReady = true,
    this.couponCode,
    this.onCouponApply,
    this.onCouponClear,
    this.onReprice,
    this.onCheckout,
    super.key,
  });

  final ValueNotifier<DraftCart> cart;
  final void Function(String productId, int quantity) onQuantityChanged;
  final ValueChanged<DraftCartLine> onLineEdit;
  final VoidCallback? onOrderDiscountEdit;
  final VoidCallback? onRemoveManualDiscounts;
  final VoidCallback onClear;
  final bool showClose;

  /// Parks the active cart; when null the save action is not offered.
  final VoidCallback? onSave;

  /// Disables cart actions while a draft write is in flight.
  final bool busy;
  final List<PromotionRule> promotionRules;
  final List<TaxRule> taxRules;
  final bool taxRulesReady;
  final String? couponCode;
  final VoidCallback? onCouponApply;
  final VoidCallback? onCouponClear;
  final ValueChanged<DraftCartLine>? onReprice;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      key: const Key('cart-panel-surface'),
      color: theme.colorScheme.surface,
      // Paint the dock separator above the full-width financial surfaces so
      // scrolling content cannot cover it. A modal sheet has no dock edge.
      foregroundDecoration: showClose
          ? null
          : BoxDecoration(
              border: Border(
                left: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueListenableBuilder<DraftCart>(
              valueListenable: cart,
              builder: (context, draft, child) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              l10n.cart,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!draft.isEmpty) ...[
                            const SizedBox(width: 8),
                            Semantics(
                              label: '${l10n.cart}: ${draft.unitCount}',
                              child: Container(
                                key: const Key('cart-item-count'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${draft.unitCount}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (onSave != null)
                      IconButton(
                        key: const Key('park-active-draft'),
                        tooltip: l10n.saveCartForLater,
                        onPressed: draft.isEmpty || busy ? null : onSave,
                        icon: const Icon(Icons.save_outlined),
                      ),
                    if (!draft.isEmpty)
                      IconButton(
                        key: const Key('clear-cart'),
                        tooltip: l10n.clearCart,
                        color: theme.colorScheme.error,
                        onPressed: busy ? null : onClear,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    if (showClose)
                      IconButton(
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ValueListenableBuilder<DraftCart>(
                valueListenable: cart,
                builder: (context, draft, child) {
                  if (draft.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(18),
                      child: _EmptyDraft(l10n: l10n),
                    );
                  }
                  final lines = draft.lines.values.toList(growable: false);
                  return CustomScrollView(
                    key: const PageStorageKey<String>('draft-cart-scroll'),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        sliver: SliverList.builder(
                          itemCount: lines.length,
                          itemBuilder: (context, index) => _CartLineTile(
                            key: ValueKey(lines[index].productId),
                            line: lines[index],
                            busy: busy,
                            onQuantityChanged: onQuantityChanged,
                            onLineEdit: onLineEdit,
                            onReprice: onReprice,
                          ),
                        ),
                      ),
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const SizedBox(height: 16),
                            _DraftSummary(
                              draft: draft,
                              busy: busy,
                              promotionRules: promotionRules,
                              taxRules: taxRules,
                              taxRulesReady: taxRulesReady,
                              couponCode: couponCode,
                              onCouponApply: onCouponApply,
                              onCouponClear: onCouponClear,
                              onOrderDiscountEdit: onOrderDiscountEdit,
                              onRemoveManualDiscounts: onRemoveManualDiscounts,
                              onCheckout: onCheckout,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _EmptyDraft extends StatelessWidget {
  const _EmptyDraft({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shopping_basket_outlined,
            size: 40,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.emptyCart,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.emptyCartHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

final class _CartLineTile extends StatelessWidget {
  const _CartLineTile({
    required this.line,
    required this.busy,
    required this.onQuantityChanged,
    required this.onLineEdit,
    this.onReprice,
    super.key,
  });

  final DraftCartLine line;
  final bool busy;
  final void Function(String productId, int quantity) onQuantityChanged;
  final ValueChanged<DraftCartLine> onLineEdit;
  final ValueChanged<DraftCartLine>? onReprice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            line.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            line.unit == QuantityUnit.each
                ? '${l10n.cartUnitPrice}: ${money.format(line.unitPrice)}'
                : '${l10n.cartUnitPrice} / ${line.unit.symbol}: ${money.format(line.unitPrice)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (line.discount.basisPoints > 0) ...[
            const SizedBox(height: 3),
            Text(
              l10n.lineDiscountValue(
                line.discount.toDecimalString().replaceAll(
                  '.',
                  money.decimalSeparator,
                ),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton.outlined(
                tooltip: l10n.decreaseQuantity,
                onPressed: busy
                    ? null
                    : () => onQuantityChanged(
                        line.productId,
                        line.quantity <=
                                (line.unit == QuantityUnit.each ? 1 : 100)
                            ? 0
                            : line.quantity -
                                  (line.unit == QuantityUnit.each ? 1 : 100),
                      ),
                icon: Icon(
                  line.quantity <= (line.unit == QuantityUnit.each ? 1 : 100)
                      ? Icons.delete_outline
                      : Icons.remove,
                  size: 20,
                ),
              ),
              TextButton(
                key: Key('edit-line-${line.productId}'),
                onPressed: busy ? null : () => onLineEdit(line),
                child: Text(
                  line.unit == QuantityUnit.each
                      ? '${line.quantity}'
                      : line.exactQuantity.display.replaceAll(
                          '.',
                          money.decimalSeparator,
                        ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton.outlined(
                tooltip: l10n.increaseQuantity,
                onPressed:
                    busy ||
                        line.quantity +
                                (line.unit == QuantityUnit.each ? 1 : 100) >
                            99999 * line.unit.scale
                    ? null
                    : () => onQuantityChanged(
                        line.productId,
                        line.quantity +
                            (line.unit == QuantityUnit.each ? 1 : 100),
                      ),
                icon: const Icon(Icons.add, size: 20),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      money.format(line.net),
                      key: Key('cart-line-net-${line.productId}'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: busy ? null : () => onLineEdit(line),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(l10n.edit, style: theme.textTheme.labelMedium),
                ),
                if (onReprice != null)
                  TextButton.icon(
                    key: Key('reprice-${line.productId}'),
                    onPressed: busy ? null : () => onReprice!(line),
                    icon: const Icon(Icons.price_change_outlined, size: 16),
                    label: Text(
                      l10n.updateLinePrice,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
        ],
      ),
    );
  }
}

final class _DraftSummary extends StatelessWidget {
  const _DraftSummary({
    required this.draft,
    required this.busy,
    required this.onOrderDiscountEdit,
    this.onRemoveManualDiscounts,
    required this.promotionRules,
    required this.taxRules,
    required this.taxRulesReady,
    required this.couponCode,
    required this.onCouponApply,
    required this.onCouponClear,
    required this.onCheckout,
  });

  final DraftCart draft;
  final bool busy;
  final VoidCallback? onOrderDiscountEdit;
  final VoidCallback? onRemoveManualDiscounts;
  final List<PromotionRule> promotionRules;
  final List<TaxRule> taxRules;
  final bool taxRulesReady;
  final String? couponCode;
  final VoidCallback? onCouponApply;
  final VoidCallback? onCouponClear;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final amounts = draft.priceBreakdown;
    final promotion = PromotionEngine.quote(
      draft,
      promotionRules,
      couponCode: couponCode,
      nowUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    final money = MoneyDisplay.of(context);
    TaxPreviewQuote? taxPreview;
    if (taxRulesReady) {
      try {
        taxPreview = TaxPreviewEngine.quote(draft, promotion, taxRules);
      } on TaxPreviewException {
        // An ambiguous or malformed configuration must never silently alter
        // a monetary total. The summary will show an explicit error instead.
      } on RangeError {
        // Malformed legacy monetary data is handled as an unavailable quote.
      } on ArgumentError {
        // An invalid currency or arithmetic input must not crash the cart.
      }
    }
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          key: const Key('cart-summary-surface'),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onOrderDiscountEdit != null)
                  OutlinedButton.icon(
                    key: const Key('order-discount-button'),
                    onPressed: busy ? null : onOrderDiscountEdit,
                    icon: const Icon(Icons.percent_rounded, size: 18),
                    label: Text(
                      l10n.orderDiscount,
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (onOrderDiscountEdit == null &&
                    draft.hasManualDiscounts &&
                    onRemoveManualDiscounts != null) ...[
                  Text(l10n.accessDiscountBlocked),
                  TextButton(
                    onPressed: busy ? null : onRemoveManualDiscounts,
                    child: Text(l10n.accessRemoveManualDiscounts),
                  ),
                ],
                if (onCouponApply != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('coupon-apply-button'),
                    onPressed: busy ? null : onCouponApply,
                    icon: const Icon(Icons.local_offer_outlined, size: 18),
                    label: Text(l10n.promoApplyCoupon),
                  ),
                  if (couponCode != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            couponCode!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: busy ? null : onCouponClear,
                          child: Text(l10n.promoRemoveCoupon),
                        ),
                      ],
                    ),
                    if (promotion.rule == null)
                      Text(
                        l10n.promoNotAvailable,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                  ],
                ],
                const SizedBox(height: 12),
                Text(
                  l10n.cartSummary,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: l10n.subtotal,
                  amount: money.format(amounts.subtotal),
                  amountKey: const Key('cart-gross-subtotal-amount'),
                ),
                const SizedBox(height: 7),
                _SummaryRow(
                  label: l10n.totalDiscount,
                  amount: money.format(
                    amounts.totalDiscount.minorUnits == 0
                        ? amounts.totalDiscount
                        : amounts.totalDiscount.times(-1),
                  ),
                ),
                if (draft.orderDiscount.basisPoints > 0) ...[
                  const SizedBox(height: 3),
                  Text(
                    '${l10n.orderDiscount}: ${draft.orderDiscount.toDecimalString().replaceAll('.', money.decimalSeparator)}%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (promotion.rule != null) ...[
                  const SizedBox(height: 7),
                  _SummaryRow(
                    label: l10n.promoDiscount,
                    amount: money.format(promotion.discount.times(-1)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.promoChosen(promotion.rule!.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                if (taxPreview != null && taxPreview.hasRules) ...[
                  Text(
                    l10n.cartTaxes,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 5),
                ],
                if (taxPreview == null)
                  _SummaryRow(
                    label: l10n.cartTaxes,
                    amount: l10n.cartTaxUnavailable,
                    mutedAmount: true,
                  )
                else if (!taxPreview.hasRules)
                  _SummaryRow(
                    label: l10n.cartTaxes,
                    amount: taxRules.isEmpty
                        ? l10n.cartTaxesNotConfigured
                        : l10n.cartTaxesNotApplicable,
                    mutedAmount: true,
                  )
                else
                  for (final line in taxPreview.lines) ...[
                    _SummaryRow(
                      label:
                          '${line.rule.name} ${TaxRateLabel.format(line.rule.rateBasisPoints, money.decimalSeparator)}%',
                      amount: money.format(line.amount),
                      amountKey: Key('cart-tax-line-${line.rule.id}'),
                    ),
                    const SizedBox(height: 5),
                  ],
              ],
            ),
          ),
        ),
        DecoratedBox(
          key: const Key('cart-total-surface'),
          decoration: BoxDecoration(
            // Tint the cart surface rather than borrowing the catalog canvas.
            color: Color.alphaBlend(
              colors.onSurface.withValues(alpha: 0.065),
              colors.surface,
            ),
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.estimatedTotal,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      taxPreview == null ? '—' : money.format(taxPreview.total),
                      key: const Key('cart-estimated-total-amount'),
                      maxLines: 1,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.cartNonFiscalNote,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('checkout-open'),
                  onPressed: busy || taxPreview == null ? null : onCheckout,
                  icon: const Icon(Icons.payments_outlined, size: 18),
                  label: Text(
                    l10n.checkoutStart,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.checkoutLocalNotice,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

final class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    this.amountKey,
    this.mutedAmount = false,
  });

  final String label;
  final String amount;
  final Key? amountKey;
  final bool mutedAmount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                key: amountKey,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: mutedAmount
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : null,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
