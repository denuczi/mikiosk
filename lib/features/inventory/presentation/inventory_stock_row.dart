import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../domain/inventory_stock.dart';
import 'inventory_format.dart';
import 'inventory_list_layout.dart';

final class InventoryStockRow extends StatelessWidget {
  const InventoryStockRow({
    required this.item,
    required this.compact,
    required this.onHistory,
    required this.onChange,
    super.key,
  });

  final CatalogItem item;
  final bool compact;
  final VoidCallback onHistory;
  final ValueChanged<InventoryStockOperation> onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final product = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (item.barcode case final barcode?)
          Text(barcode, style: InventoryListLayout.muted(context)),
        if (!item.isActive)
          Text(l10n.inactive, style: InventoryListLayout.muted(context)),
      ],
    );
    final physical = InventoryValue(
      label: l10n.inventoryPhysical,
      value: inventoryQuantity(
        context,
        item.stockSteps,
        item.unit,
        compact: true,
      ),
      compact: compact,
    );
    final reserved = InventoryValue(
      label: l10n.inventoryReserved,
      value: inventoryQuantity(
        context,
        item.reservedSteps,
        item.unit,
        compact: true,
      ),
      compact: compact,
    );
    final available = InventoryValue(
      label: l10n.inventoryAvailable,
      value: inventoryQuantity(
        context,
        item.availableSteps,
        item.unit,
        compact: true,
      ),
      compact: compact,
      emphasized: true,
      color: item.availableSteps == 0 ? theme.colorScheme.error : null,
    );
    final actions = Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: compact ? WrapAlignment.start : WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton(
          tooltip: l10n.inventoryHistory,
          onPressed: onHistory,
          icon: const Icon(Icons.history),
        ),
        PopupMenuButton<InventoryStockOperation>(
          key: Key('inventory-manage-${item.id}'),
          tooltip: l10n.inventoryManageStock,
          onSelected: onChange,
          itemBuilder: (_) => [
            PopupMenuItem(
              value: InventoryStockOperation.receipt,
              child: Text(l10n.inventoryReceipt),
            ),
            PopupMenuItem(
              value: InventoryStockOperation.adjustment,
              child: Text(l10n.inventoryAdjustment),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    l10n.inventoryManageAction,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                const Icon(Icons.arrow_drop_down, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
    return InventoryListRow(
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                product,
                const SizedBox(height: 12),
                InventoryCompactValues(values: [physical, reserved, available]),
                const SizedBox(height: 4),
                actions,
              ],
            )
          : InventoryColumns(
              flex: InventoryListLayout.stockColumns,
              cells: [product, physical, reserved, available, actions],
            ),
    );
  }
}
