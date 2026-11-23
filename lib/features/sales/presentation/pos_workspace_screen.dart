import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/pos_theme.dart';
import '../../../app/providers.dart';
import '../../../core/presentation/money_display.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../app/widgets/search_shortcuts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/draft_cart.dart';
import '../domain/price_calculation.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../taxes/domain/tax_rule.dart';
import 'coupon_dialog.dart';
import 'cart_adjustment_dialogs.dart';
import 'widgets/draft_cart_panel.dart';

/// Fast-selling workspace. Catalog administration has its own screen.
/// Checkout is deliberately disabled until monetary, stock and payment writes
/// are committed as a single audited SQLite transaction.
final class PosWorkspaceScreen extends ConsumerStatefulWidget {
  const PosWorkspaceScreen({
    required this.store,
    required this.onManageProducts,
    required this.active,
    super.key,
  });

  final StoreConfiguration store;
  final VoidCallback onManageProducts;
  final bool active;

  @override
  ConsumerState<PosWorkspaceScreen> createState() => _PosWorkspaceScreenState();
}

final class _PosWorkspaceScreenState extends ConsumerState<PosWorkspaceScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  late final ValueNotifier<DraftCart> _cart;
  Timer? _searchDebounce;
  String _query = '';
  String? _categoryId;
  static const int _pageSize = 60;
  int _offset = 0;
  final ValueNotifier<String?> _couponCode = ValueNotifier(null);

  void _movePage(int direction) {
    setState(() => _offset += _pageSize * direction);
  }

  @override
  void initState() {
    super.initState();
    _cart = ValueNotifier(
      DraftCart(currency: ref.read(countryPackProvider).currency),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
  }

  void _focusSearch() {
    if (!mounted || !widget.active) {
      return;
    }
    _searchFocus.requestFocus();
    _searchController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _searchController.text.length,
    );
  }

  @override
  void didUpdateWidget(covariant PosWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusSearch();
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _cart.dispose();
    _couponCode.dispose();
    super.dispose();
  }

  void _searchChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 140), () {
      if (mounted) {
        setState(() {
          _query = text.trim();
          _offset = 0;
        });
      }
    });
  }

  Future<void> _searchSubmitted(String text) async {
    _searchDebounce?.cancel();
    final code = text.trim();
    if (code.isEmpty) {
      setState(() {
        _query = '';
        _offset = 0;
      });
      return;
    }
    // Indexed lookup avoids keeping an in-memory barcode map for every item.
    try {
      final matching = await ref
          .read(catalogRepositoryProvider)
          .findSellableByBarcode(code);
      if (!mounted || !widget.active || _searchController.text.trim() != code) {
        return;
      }
      if (matching != null) {
        _addToCart(matching);
        _searchController.clear();
        setState(() {
          _query = '';
          _offset = 0;
        });
        _focusSearch();
      } else {
        setState(() {
          _query = code;
          _offset = 0;
        });
      }
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.catalogLoadFailed),
        ),
      );
    }
  }

  Future<void> _chooseCategory(List<ProductCategory> categories) async {
    final selection = await showDialog<CategorySelection>(
      context: context,
      builder: (context) => CategoryPickerDialog(
        categories: categories,
        selectedCategoryId: _categoryId,
        forProduct: false,
      ),
    );
    if (selection != null && mounted) {
      setState(() {
        _categoryId = selection.categoryId;
        _offset = 0;
      });
      _focusSearch();
    }
  }

  void _addToCart(CatalogItem item) {
    try {
      _cart.value = _cart.value.add(item);
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
    } on Object {
      // Display a safe message instead of propagating malformed legacy data,
      // currency mismatches or arithmetic overflow to the widget tree.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.cartAddFailed)),
      );
    }
  }

  void _changeQuantity(String id, int quantity) {
    try {
      _cart.value = _cart.value.withQuantity(id, quantity);
    } on RangeError {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.cartAddFailed)),
      );
    }
  }

  Future<void> _editCartLine(DraftCartLine line) async {
    final adjustment = await showDialog<CartLineAdjustment>(
      context: context,
      builder: (context) => CartLineAdjustmentDialog(line: line),
    );
    if (!mounted || adjustment == null) return;
    try {
      _cart.value = _cart.value.withLineOptions(
        line.productId,
        quantity: adjustment.quantity,
        discount: adjustment.discount,
      );
    } on RangeError {
      _showCartAdjustmentError();
    } on StateError {
      _showCartAdjustmentError();
    }
  }

  Future<void> _editOrderDiscount() async {
    final discount = await showDialog<DiscountRate>(
      context: context,
      builder: (context) =>
          CartDiscountDialog(initial: _cart.value.orderDiscount),
    );
    if (!mounted || discount == null) return;
    try {
      _cart.value = _cart.value.withOrderDiscount(discount);
    } on RangeError {
      _showCartAdjustmentError();
    }
  }

  void _showCartAdjustmentError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.invalidCartAdjustment),
      ),
    );
  }

  Future<void> _confirmClearCart() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearCart),
        content: Text(l10n.clearCartConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.clearCart),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _cart.value = _cart.value.clear();
      _couponCode.value = null;
    }
  }

  Future<void> _applyCoupon() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const CouponDialog(),
    );
    if (!mounted || code == null) {
      return;
    }
    List<PromotionRule> rules;
    try {
      rules = await ref.read(promotionRulesProvider.future);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.promoFailed)),
        );
      }
      return;
    }
    if (!mounted) {
      return;
    }
    final quote = PromotionEngine.quote(
      _cart.value,
      rules,
      couponCode: code,
      nowUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    if (quote.rule == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.promoNotAvailable),
        ),
      );
      return;
    }
    _couponCode.value = code;
  }

  void _removeCoupon() => _couponCode.value = null;

  void _showCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 470),
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.84,
          child: Consumer(
            builder: (context, ref, child) {
              final taxState = ref.watch(taxRulesProvider);
              final taxData = taxState.value;
              final promotions =
                  ref.watch(promotionRulesProvider).value ??
                  const <PromotionRule>[];
              return ValueListenableBuilder<String?>(
                valueListenable: _couponCode,
                builder: (context, code, child) => DraftCartPanel(
                  cart: _cart,
                  onQuantityChanged: _changeQuantity,
                  onLineEdit: _editCartLine,
                  onOrderDiscountEdit: _editOrderDiscount,
                  onClear: _confirmClearCart,
                  showClose: true,
                  promotionRules: promotions,
                  taxRules: taxData ?? const <TaxRule>[],
                  taxRulesReady: taxData != null && !taxState.hasError,
                  couponCode: code,
                  onCouponApply: _applyCoupon,
                  onCouponClear: _removeCoupon,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categoryState = ref.watch(catalogCategoriesProvider);
    final pageQuery = CatalogPageQuery(
      scope: CatalogPageScope.sellable,
      search: _query,
      categoryId: _categoryId,
      offset: _offset,
      limit: _pageSize,
    );
    final itemsState = ref.watch(catalogPageProvider(pageQuery));
    final categories = categoryState.value ?? const <ProductCategory>[];
    final promotions =
        ref.watch(promotionRulesProvider).value ?? const <PromotionRule>[];
    final taxState = ref.watch(taxRulesProvider);
    final taxRules = taxState.value ?? const <TaxRule>[];

    return CallbackShortcuts(
      bindings: searchShortcutBindings(
        Localizations.localeOf(context),
        _focusSearch,
      ),
      child: Focus(
        autofocus: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dockCart = constraints.maxWidth >= 920;
            return Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          constraints.maxWidth >= 1050 ? 32 : 18,
                          22,
                          constraints.maxWidth >= 1050 ? 32 : 18,
                          18,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _WorkspaceHeader(
                              storeName: widget.store.businessName,
                              cart: _cart,
                              showCartButton: !dockCart,
                              onShowCart: _showCart,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.pointOfSale,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.7,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.posReady,
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              key: const Key('catalog-search'),
                              controller: _searchController,
                              focusNode: _searchFocus,
                              autofocus: true,
                              onChanged: _searchChanged,
                              onSubmitted: _searchSubmitted,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search_rounded),
                                hintText: l10n.searchProducts,
                                suffixIcon: _searchController.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l10n.cancel,
                                        icon: const Icon(Icons.close_rounded),
                                        onPressed: () {
                                          _searchController.clear();
                                          _searchChanged('');
                                        },
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.searchHint,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text(
                                  l10n.catalog,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(width: 10),
                                if (itemsState.value
                                    case final CatalogPage page)
                                  _CountPill(count: page.total),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 255,
                                      ),
                                      child: OutlinedButton.icon(
                                        key: const Key('pos-category-filter'),
                                        onPressed: () =>
                                            _chooseCategory(categories),
                                        icon: const Icon(
                                          Icons.filter_list_rounded,
                                        ),
                                        label: Text(
                                          l10n.categoryFilterValue(
                                            categories
                                                    .where(
                                                      (category) =>
                                                          category.id ==
                                                          _categoryId,
                                                    )
                                                    .isEmpty
                                                ? l10n.allCategories
                                                : categories
                                                      .firstWhere(
                                                        (category) =>
                                                            category.id ==
                                                            _categoryId,
                                                      )
                                                      .name,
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
                              child: itemsState.when(
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (error, stackTrace) => _CatalogNotice(
                                  icon: Icons.error_outline_rounded,
                                  title: l10n.catalogLoadFailed,
                                  caption: l10n.retry,
                                  onAction: () => ref.invalidate(
                                    catalogPageProvider(pageQuery),
                                  ),
                                ),
                                data: (page) {
                                  if (page.items.isEmpty && _offset > 0) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                          if (mounted &&
                                              _offset == pageQuery.offset) {
                                            setState(
                                              () => _offset = (page.total == 0
                                                  ? 0
                                                  : ((page.total - 1) ~/
                                                            _pageSize) *
                                                        _pageSize),
                                            );
                                          }
                                        });
                                  }
                                  if (page.total == 0) {
                                    // Check only one unfiltered row to distinguish
                                    // an empty store from a catalog of inactive items.
                                    final unfiltered =
                                        _query.isEmpty && _categoryId == null
                                        ? ref.watch(
                                            catalogPageProvider(
                                              const CatalogPageQuery(
                                                scope: CatalogPageScope.live,
                                                limit: 1,
                                              ),
                                            ),
                                          )
                                        : null;
                                    final hasUnsellableProducts =
                                        (unfiltered?.value?.total ?? 0) > 0;
                                    return _CatalogNotice(
                                      icon:
                                          _query.isEmpty && _categoryId == null
                                          ? Icons.inventory_2_outlined
                                          : Icons.search_off_rounded,
                                      title: hasUnsellableProducts
                                          ? l10n.noSellableProducts
                                          : (_query.isEmpty &&
                                                    _categoryId == null
                                                ? l10n.catalogEmptyTitle
                                                : l10n.noSearchResults),
                                      caption: l10n.catalogEmptySubtitle,
                                      onAction: widget.onManageProducts,
                                      actionLabel: l10n.manageProducts,
                                    );
                                  }
                                  final names = {
                                    for (final category in categories)
                                      category.id: category.name,
                                  };
                                  return Column(
                                    children: [
                                      Expanded(
                                        child: LayoutBuilder(
                                          builder: (context, layout) =>
                                              GridView.builder(
                                                key: const Key(
                                                  'catalog-product-grid',
                                                ),
                                                padding: const EdgeInsets.only(
                                                  bottom: 18,
                                                ),
                                                itemCount: page.items.length,
                                                gridDelegate:
                                                    SliverGridDelegateWithMaxCrossAxisExtent(
                                                      maxCrossAxisExtent:
                                                          layout.maxWidth < 480
                                                          ? 430
                                                          : 320,
                                                      mainAxisExtent: 173,
                                                      crossAxisSpacing: 14,
                                                      mainAxisSpacing: 14,
                                                    ),
                                                itemBuilder: (context, index) {
                                                  final item =
                                                      page.items[index];
                                                  return _ProductCard(
                                                    key: ValueKey(item.id),
                                                    item: item,
                                                    categoryName:
                                                        names[item
                                                            .categoryId] ??
                                                        l10n.emptyCategory,
                                                    onAdd: () =>
                                                        _addToCart(item),
                                                  );
                                                },
                                              ),
                                        ),
                                      ),
                                      CatalogPager(
                                        offset: _offset,
                                        limit: _pageSize,
                                        total: page.total,
                                        onPrevious: () => _movePage(-1),
                                        onNext: () => _movePage(1),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (dockCart)
                      SizedBox(
                        width: 334,
                        child: ValueListenableBuilder<String?>(
                          valueListenable: _couponCode,
                          builder: (context, code, child) => DraftCartPanel(
                            cart: _cart,
                            onQuantityChanged: _changeQuantity,
                            onLineEdit: _editCartLine,
                            onOrderDiscountEdit: _editOrderDiscount,
                            onClear: _confirmClearCart,
                            showClose: false,
                            promotionRules: promotions,
                            taxRules: taxRules,
                            taxRulesReady:
                                taxState.value != null && !taxState.hasError,
                            couponCode: code,
                            onCouponApply: _applyCoupon,
                            onCouponClear: _removeCoupon,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: PosPalette.accent,
      borderRadius: BorderRadius.circular(11),
    ),
    child: const Icon(
      Icons.shopping_basket_outlined,
      size: 21,
      color: PosPalette.ink,
    ),
  );
}

final class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({
    required this.storeName,
    required this.cart,
    required this.showCartButton,
    required this.onShowCart,
  });

  final String storeName;
  final ValueNotifier<DraftCart> cart;
  final bool showCartButton;
  final VoidCallback onShowCart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        const _BrandMark(),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            storeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        if (showCartButton)
          ValueListenableBuilder<DraftCart>(
            valueListenable: cart,
            builder: (context, value, child) => IconButton.outlined(
              tooltip: l10n.showCart,
              onPressed: onShowCart,
              icon: Badge.count(
                count: value.unitCount,
                isLabelVisible: value.unitCount > 0,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

final class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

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

final class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.item,
    required this.categoryName,
    required this.onAdd,
    super.key,
  });

  final CatalogItem item;
  final String categoryName;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.isActive ? onAdd : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(17, 10, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                item.barcode ?? (item.isActive ? '' : l10n.inactive),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      MoneyDisplay.of(context).format(item.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: l10n.addToCart,
                    child: IconButton.filled(
                      key: Key('add-${item.id}'),
                      onPressed: item.isActive ? onAdd : null,
                      style: IconButton.styleFrom(
                        backgroundColor: PosPalette.accent,
                        foregroundColor: PosPalette.ink,
                        disabledBackgroundColor: Theme.of(context).dividerColor,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 22),
                    ),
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

final class _CatalogNotice extends StatelessWidget {
  const _CatalogNotice({
    required this.icon,
    required this.title,
    required this.caption,
    this.onAction,
    this.actionLabel,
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
            child: Icon(icon, size: 38, color: PosPalette.ink),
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
