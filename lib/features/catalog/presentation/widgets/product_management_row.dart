import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/product_image_view.dart';
import '../../../../core/presentation/barcode_label.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/catalog_models.dart';
import '../../domain/stock_quantity.dart';

final class ProductManagementRow extends StatelessWidget {
  const ProductManagementRow({
    required this.item,
    required this.category,
    required this.onEdit,
    required this.onCostHistory,
    required this.selected,
    required this.onSelect,
    required this.onDelete,
    required this.onRestore,
    required this.archived,
    required this.busy,
    super.key,
  });

  final CatalogItem item;
  final String category;
  final VoidCallback onEdit;
  final VoidCallback onCostHistory;
  final bool selected;
  final VoidCallback? onSelect;
  final VoidCallback onDelete;
  final VoidCallback onRestore;
  final bool archived;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: archived || busy ? null : onEdit,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(14),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              final barcode = barcodeLabel(item.barcode);
              final identity = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!archived)
                    Semantics(
                      label: item.name,
                      child: Checkbox(
                        key: Key('select-product-${item.id}'),
                        value: selected,
                        onChanged: busy || onSelect == null
                            ? null
                            : (_) => onSelect!(),
                      ),
                    ),
                  ProductImageView(
                    key: Key('manage-product-image-${item.id}'),
                    imagePath: item.imagePath,
                    width: 42,
                    height: 42,
                    borderRadius: 9,
                    semanticLabel: item.name,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          [category, ?barcode].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        if (!archived) ...[
                          const SizedBox(height: 5),
                          Text(
                            item.availableSteps <= 0
                                ? l10n.outOfStock
                                : '${l10n.productStock}: ${StockQuantity.decimal(item.availableSteps, item.unit).replaceAll('.', MoneyDisplay.of(context).decimalSeparator)}${item.unit == QuantityUnit.each ? '' : ' ${item.unit.symbol}'}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: item.availableSteps <= 0
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (item.reservedSteps > 0)
                            Text(
                              l10n.stockReserved,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                        if (archived || !item.isActive) ...[
                          const SizedBox(height: 5),
                          Text(
                            archived ? l10n.deletedItemStatus : l10n.inactive,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
              final money = MoneyDisplay.of(context);
              final price = Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money.format(item.price),
                    maxLines: 2,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (item.cost case final cost?)
                    Text(
                      '${l10n.productCost}: ${money.format(cost)}',
                      maxLines: 2,
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              );
              final actions = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: Key('product-cost-history-${item.id}'),
                    tooltip: l10n.productMonetaryHistory,
                    icon: const Icon(Icons.history_rounded),
                    onPressed: busy ? null : onCostHistory,
                  ),
                  if (archived) ...[
                    IconButton(
                      key: Key('restore-product-${item.id}'),
                      tooltip: l10n.restoreProduct,
                      icon: const Icon(Icons.restore_rounded),
                      onPressed: busy ? null : onRestore,
                    ),
                  ] else ...[
                    IconButton(
                      key: Key('edit-product-${item.id}'),
                      tooltip: l10n.editProduct,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: busy ? null : onEdit,
                    ),
                    IconButton(
                      key: Key('delete-product-${item.id}'),
                      tooltip: l10n.deleteProduct,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: busy ? null : onDelete,
                    ),
                  ],
                ],
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    identity,
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: price),
                        actions,
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 3, child: identity),
                  const SizedBox(width: 18),
                  Expanded(child: price),
                  const SizedBox(width: 10),
                  actions,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
