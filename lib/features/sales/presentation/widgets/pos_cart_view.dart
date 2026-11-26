import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../access/domain/access_policy.dart';
import '../../../promotions/domain/promotion_rule.dart';
import '../../../taxes/domain/tax_rule.dart';
import '../../domain/draft_cart.dart';
import 'draft_cart_panel.dart';

/// The cart dock and compact sheet use the same controls and subscriptions.
/// Tax/promotion changes rebuild this pane rather than the catalog workspace.
final class PosCartView extends ConsumerWidget {
  const PosCartView({
    required this.cart,
    required this.couponCode,
    required this.busy,
    required this.showClose,
    required this.onQuantityChanged,
    required this.onLineEdit,
    required this.onOrderDiscountEdit,
    required this.canRemoveManualDiscounts,
    required this.onRemoveManualDiscounts,
    required this.onClear,
    required this.onSave,
    required this.onCouponApply,
    required this.onCouponClear,
    required this.onReprice,
    required this.onCheckout,
    super.key,
  });

  final ValueNotifier<DraftCart> cart;
  final ValueNotifier<String?> couponCode;
  final ValueNotifier<bool> busy;
  final bool showClose;
  final void Function(String, int) onQuantityChanged;
  final ValueChanged<DraftCartLine> onLineEdit;
  final VoidCallback? onOrderDiscountEdit;
  final bool Function() canRemoveManualDiscounts;
  final VoidCallback onRemoveManualDiscounts;
  final VoidCallback onClear, onSave, onCouponApply, onCouponClear, onCheckout;
  final ValueChanged<DraftCartLine> onReprice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taxes = ref.watch(taxRulesProvider);
    final promotions =
        ref.watch(promotionRulesProvider).value ?? const <PromotionRule>[];
    final access = ref.watch(commercialAccessProvider);
    return ValueListenableBuilder<bool>(
      valueListenable: busy,
      builder: (context, working, child) => ValueListenableBuilder<String?>(
        valueListenable: couponCode,
        builder: (context, code, child) => DraftCartPanel(
          cart: cart,
          onQuantityChanged: onQuantityChanged,
          onLineEdit: onLineEdit,
          onOrderDiscountEdit: onOrderDiscountEdit,
          onRemoveManualDiscounts:
              !access.allows(AccessAction.manualDiscount) &&
                  canRemoveManualDiscounts()
              ? onRemoveManualDiscounts
              : null,
          onClear: onClear,
          showClose: showClose,
          onSave: onSave,
          busy: working,
          promotionRules: promotions,
          taxRules: taxes.value ?? const <TaxRule>[],
          taxRulesReady: taxes.value != null && !taxes.hasError,
          couponCode: code,
          onCouponApply: onCouponApply,
          onCouponClear: onCouponClear,
          onReprice: onReprice,
          onCheckout: onCheckout,
        ),
      ),
    );
  }
}
