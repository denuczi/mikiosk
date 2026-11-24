import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/catalog_models.dart';

/// Selection controls stay separate from navigation and catalog filters.
final class ProductSelectionBar extends StatelessWidget {
  const ProductSelectionBar({
    required this.page,
    required this.selectedCount,
    required this.allSelected,
    required this.pageSelected,
    required this.busy,
    required this.onTogglePage,
    required this.onSelectAll,
    required this.onClear,
    required this.onDelete,
    super.key,
  });

  final CatalogPage page;
  final int selectedCount;
  final bool allSelected;
  final bool pageSelected;
  final bool busy;
  final VoidCallback onTogglePage;
  final VoidCallback onSelectAll;
  final VoidCallback onClear;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hasSelection = selectedCount > 0;
    final bool? checked = allSelected || pageSelected
        ? true
        : hasSelection
        ? null
        : false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: l10n.selectProductPage,
                    child: Checkbox(
                      key: const Key('select-product-page'),
                      tristate: true,
                      value: checked,
                      onChanged: busy || page.items.isEmpty
                          ? null
                          : (_) => onTogglePage(),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      hasSelection
                          ? l10n.selectedProductCount(selectedCount)
                          : l10n.productResultCount(page.total),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              if (hasSelection)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    TextButton(
                      key: const Key('clear-product-selection'),
                      onPressed: busy ? null : onClear,
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onSurfaceVariant,
                      ),
                      child: Text(l10n.clearProductSelection),
                    ),
                    TextButton.icon(
                      key: const Key('archive-selected-products'),
                      onPressed: busy ? null : onDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(l10n.deleteSelectedProducts),
                    ),
                  ],
                ),
            ],
          ),
        ),
        // Offer a wider scope only after selecting the visible results.
        // The repository still validates the captured count and revision.
        if (!allSelected && pageSelected && page.total > page.items.length)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('select-all-matching-products'),
              onPressed: busy ? null : onSelectAll,
              child: Text(l10n.selectAllProducts(page.total)),
            ),
          ),
        Divider(height: 1, color: theme.dividerColor),
      ],
    );
  }
}
