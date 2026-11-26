import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/draft_cart.dart';
import 'saved_carts_button.dart';

final class PosWorkspaceHeader extends StatelessWidget {
  const PosWorkspaceHeader({
    required this.storeName,
    required this.cart,
    required this.showCartButton,
    required this.onShowCart,
    required this.savedCartCount,
    required this.savedCartsSelected,
    required this.savedCartsBusy,
    required this.scanBusy,
    required this.onToggleSavedCarts,
    super.key,
  });

  final String storeName;
  final ValueNotifier<DraftCart> cart;
  final bool showCartButton;
  final VoidCallback? onShowCart;
  final int savedCartCount;
  final bool savedCartsSelected;
  final bool savedCartsBusy;
  final bool scanBusy;
  final VoidCallback onToggleSavedCarts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Scale the threshold with the text scaler so large fonts degrade to
        // the badged icon before the store name or actions clip.
        final compact =
            constraints.maxWidth <
            560 * MediaQuery.textScalerOf(context).scale(1);
        return Row(
          children: [
            Expanded(
              child: Text(
                storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (savedCartsBusy)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Tooltip(
                  message: scanBusy ? l10n.posScanProcessing : l10n.draftSaving,
                  child: const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            SavedCartsButton(
              count: savedCartCount,
              selected: savedCartsSelected,
              busy: savedCartsBusy,
              compact: compact,
              onPressed: onToggleSavedCarts,
            ),
            if (showCartButton) ...[
              const SizedBox(width: 8),
              ValueListenableBuilder<DraftCart>(
                valueListenable: cart,
                builder: (context, value, child) => IconButton.outlined(
                  key: const Key('open-cart-sheet'),
                  tooltip: l10n.showCart,
                  onPressed: onShowCart,
                  icon: Badge.count(
                    count: value.unitCount,
                    isLabelVisible: value.unitCount > 0,
                    child: const Icon(Icons.shopping_cart_outlined),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

final class PosCountPill extends StatelessWidget {
  const PosCountPill({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text('$count', style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

final class PosCatalogNotice extends StatelessWidget {
  const PosCatalogNotice({
    required this.icon,
    required this.title,
    required this.caption,
    this.onAction,
    this.actionLabel,
    super.key,
  });

  final IconData icon;
  final String title;
  final String caption;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              icon,
              size: 38,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel ?? caption),
            ),
          ],
        ],
      ),
    ),
  );
}

/// A recovered financial session is informational, not an automatic closing.
final class PosRecoveredCashNotice extends StatelessWidget {
  const PosRecoveredCashNotice({
    required this.openedAt,
    required this.onReview,
    required this.onContinue,
    super.key,
  });

  final int openedAt;
  final VoidCallback? onReview;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final local = DateTime.fromMillisecondsSinceEpoch(openedAt);
    final material = MaterialLocalizations.of(context);
    final date = material.formatShortDate(local);
    final time = material.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    final theme = Theme.of(context);
    return Container(
      key: const Key('pos-recovered-cash'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        border: Border.all(color: colors.primary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: colors.primary, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.cashRecoveredTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.cashRecoveredNotice('$date · $time'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          );
          final actions = Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              if (onReview != null)
                FilledButton.icon(
                  key: const Key('pos-recovered-cash-review'),
                  onPressed: onReview,
                  icon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                  ),
                  label: Text(l10n.cashRecoveredReview),
                ),
              TextButton(
                key: const Key('pos-recovered-cash-continue'),
                onPressed: onContinue,
                child: Text(l10n.cashRecoveredContinue),
              ),
            ],
          );
          if (constraints.maxWidth >= 760 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18) {
            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                actions,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [info, const SizedBox(height: 8), actions],
          );
        },
      ),
    );
  }
}
