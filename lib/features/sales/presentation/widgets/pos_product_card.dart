import 'package:material_ui/material_ui.dart';

import '../../../../app/design/pos_theme.dart';
import '../../../../app/widgets/product_image_view.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../core/presentation/barcode_label.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../catalog/domain/catalog_models.dart';
import '../../../catalog/domain/stock_quantity.dart';

/// A compact selling card: photography uses spare body space, never a
/// mandatory banner. The price and add action share a stable bottom row.
final class PosProductCard extends StatelessWidget {
  const PosProductCard({
    required this.item,
    required this.categoryName,
    required this.onAdd,
    super.key,
  });

  final CatalogItem item;
  final String? categoryName;
  final VoidCallback? onAdd;

  /// Allow the metadata and action row to grow with system text scaling.
  static double extent(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(16);
    return 184.0 + (scaled - 16).clamp(0.0, double.infinity).toDouble() * 6;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final price = item.unit == QuantityUnit.each
        ? money.format(item.price)
        : '${money.format(item.price)} / ${item.unit.symbol}';
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.canSell ? onAdd : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final metadata = _ProductMetadata(
                      item: item,
                      categoryName: categoryName,
                    );
                    final path = item.imagePath;
                    if (path == null || path.isEmpty) return metadata;
                    final imageWidth = (constraints.maxWidth * 0.46)
                        .clamp(0.0, 144.0)
                        .toDouble();
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: metadata),
                        const SizedBox(width: 8),
                        ProductImageView(
                          key: Key('pos-product-image-${item.id}'),
                          imagePath: path,
                          width: imageWidth,
                          height: constraints.maxHeight,
                          fit: BoxFit.contain,
                          borderRadius: 8,
                          showPlaceholder: false,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        price,
                        maxLines: 1,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: Key('add-${item.id}'),
                    tooltip: !item.isActive
                        ? l10n.inactive
                        : item.canSell
                        ? l10n.addToCart
                        : l10n.outOfStock,
                    onPressed: item.canSell ? onAdd : null,
                    style: IconButton.styleFrom(
                      backgroundColor: PosPalette.selectionColor(context),
                      foregroundColor: PosPalette.selectionInk(context),
                      disabledBackgroundColor: theme.dividerColor,
                      minimumSize: const Size(44, 44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 22),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _ProductMetadata extends StatelessWidget {
  const _ProductMetadata({required this.item, required this.categoryName});

  final CatalogItem item;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final barcode = barcodeLabel(item.barcode);
    final category = categoryName;
    final secondary = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (category != null && category.trim().isNotEmpty)
          Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: secondary),
          ),
        Tooltip(
          message: item.name,
          waitDuration: const Duration(milliseconds: 350),
          excludeFromSemantics: true,
          child: Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ),
        if (barcode != null) ...[
          const SizedBox(height: 2),
          Text(
            barcode,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
        ],
        const SizedBox(height: 2),
        Text(
          item.availableSteps <= 0
              ? l10n.outOfStock
              : '${l10n.productStock}: ${StockQuantity.decimal(item.availableSteps, item.unit).replaceAll('.', MoneyDisplay.of(context).decimalSeparator)}${item.unit == QuantityUnit.each ? '' : ' ${item.unit.symbol}'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: item.availableSteps <= 0
                ? theme.colorScheme.error
                : secondary,
          ),
        ),
        if (!item.isActive) ...[
          const SizedBox(height: 2),
          Text(
            l10n.inactive,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
        ],
      ],
    );
  }
}
