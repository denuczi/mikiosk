import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../../app/widgets/catalog_pager.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../access/domain/access_policy.dart';
import '../../../catalog/domain/catalog_models.dart';
import 'pos_product_card.dart';
import 'pos_workspace_widgets.dart';

/// Owns only visible catalog queries. The caller owns filters and durable cart
/// operations, so unmounting this pane never drops a cart write.
final class PosCatalogPane extends ConsumerWidget {
  const PosCatalogPane({
    required this.query,
    required this.addBusy,
    required this.onAdd,
    required this.onChooseCategory,
    required this.onManageProducts,
    required this.onPageChanged,
    super.key,
  });

  final CatalogPageQuery query;
  final bool addBusy;
  final ValueChanged<CatalogItem> onAdd;
  final ValueChanged<List<ProductCategory>> onChooseCategory;
  final VoidCallback onManageProducts;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final categories =
        ref.watch(catalogCategoriesProvider).value ?? const <ProductCategory>[];
    final items = ref.watch(catalogPageProvider(query));
    final names = {
      for (final category in categories) category.id: category.name,
    };
    final unfiltered = query.search.isEmpty && query.categoryId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              l10n.catalog,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 10),
            if (items.value case final CatalogPage page)
              PosCountPill(count: page.total),
            const SizedBox(width: 10),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 255),
                  child: OutlinedButton.icon(
                    key: const Key('pos-category-filter'),
                    onPressed: () => onChooseCategory(categories),
                    icon: const Icon(Icons.filter_list_rounded),
                    label: Text(
                      l10n.categoryFilterValue(
                        names[query.categoryId] ?? l10n.allCategories,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => PosCatalogNotice(
              icon: Icons.error_outline_rounded,
              title: l10n.catalogLoadFailed,
              caption: l10n.retry,
              onAction: () => ref.invalidate(catalogPageProvider(query)),
            ),
            data: (page) {
              if (page.items.isEmpty && query.offset > 0) {
                final offset = page.total == 0
                    ? 0
                    : ((page.total - 1) ~/ query.limit) * query.limit;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) onPageChanged(offset);
                });
              }
              if (page.total == 0) {
                final hasUnsellableProducts =
                    unfiltered &&
                    (ref
                                .watch(
                                  catalogPageProvider(
                                    const CatalogPageQuery(
                                      scope: CatalogPageScope.live,
                                      limit: 1,
                                    ),
                                  ),
                                )
                                .value
                                ?.total ??
                            0) >
                        0;
                return PosCatalogNotice(
                  icon: unfiltered
                      ? Icons.inventory_2_outlined
                      : Icons.search_off_rounded,
                  title: hasUnsellableProducts
                      ? l10n.noSellableProducts
                      : unfiltered
                      ? l10n.catalogEmptyTitle
                      : l10n.noSearchResults,
                  caption: l10n.catalogEmptySubtitle,
                  onAction:
                      ref
                          .read(commercialAccessProvider)
                          .allows(AccessAction.manageCatalog)
                      ? onManageProducts
                      : null,
                  actionLabel: l10n.manageProducts,
                );
              }
              return Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, layout) => GridView.builder(
                        key: const Key('catalog-product-grid'),
                        padding: const EdgeInsets.only(bottom: 18),
                        itemCount: page.items.length,
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: layout.maxWidth < 480 ? 430 : 320,
                          mainAxisExtent: PosProductCard.extent(context),
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemBuilder: (context, index) {
                          final item = page.items[index];
                          return PosProductCard(
                            key: ValueKey(item.id),
                            item: item,
                            categoryName: names[item.categoryId],
                            onAdd: addBusy ? null : () => onAdd(item),
                          );
                        },
                      ),
                    ),
                  ),
                  CatalogPager(
                    offset: query.offset,
                    limit: query.limit,
                    total: page.total,
                    onPrevious: () => onPageChanged(query.offset - query.limit),
                    onNext: () => onPageChanged(query.offset + query.limit),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
