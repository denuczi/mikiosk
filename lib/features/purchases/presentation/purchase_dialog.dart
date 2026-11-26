import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../core/data/uuid_v7_generator.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../domain/purchase.dart';

final class PurchaseDialog extends ConsumerStatefulWidget {
  const PurchaseDialog({
    required this.supplier,
    required this.repository,
    required this.currency,
    super.key,
  });
  final Supplier supplier;
  final PurchaseRepository repository;
  final Currency currency;
  @override
  ConsumerState<PurchaseDialog> createState() => _PurchaseDialogState();
}

final class _PurchaseDialogState extends ConsumerState<PurchaseDialog> {
  final _id = const UuidV7Generator().next();
  final _reference = TextEditingController();
  final _lines = <String, PurchaseLine>{};
  bool _updateCost = false;
  bool _busy = false;
  bool _editing = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _edit(CatalogItem product) async {
    if (_busy ||
        _editing ||
        (!_lines.containsKey(product.id) &&
            _lines.length >= PurchaseDraft.maxLines)) {
      return;
    }
    _editing = true;
    try {
      final line = await showDialog<PurchaseLine>(
        context: context,
        builder: (_) =>
            _LineDialog(product: product, initial: _lines[product.id]),
      );
      if (mounted && line != null) {
        setState(() {
          _lines[product.id] = line;
          _error = null;
        });
      }
    } finally {
      _editing = false;
    }
  }

  Money? get _total {
    try {
      return _lines.values.fold<Money>(
        Money(0, widget.currency),
        (sum, line) => sum + line.total,
      );
    } on Object {
      return null;
    }
  }

  Future<void> _save() async {
    if (_busy || _lines.isEmpty || _total == null) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.receive(
        PurchaseDraft(
          id: _id,
          supplier: widget.supplier,
          reference: _reference.text,
          currency: widget.currency,
          lines: _lines.values.toList(),
          updateCost: _updateCost,
        ),
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = l10n.purchaseReceiveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final total = _total;
    final size = MediaQuery.sizeOf(context);
    final lines = _lines.values.toList(growable: false);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.purchaseReceive),
        content: SizedBox(
          width: 880,
          height: math.max(140.0, math.min(440.0, size.height - 230)),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.purchaseSuppliers,
                            style: theme.textTheme.labelMedium,
                          ),
                          Text(
                            widget.supplier.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(l10n.purchaseNoPayment, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                TextField(
                  controller: _reference,
                  enabled: !_busy,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: l10n.purchaseDocumentReference,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 680;
                    final browser = _ProductBrowser(
                      busy: _busy,
                      selected: _lines.keys.toSet(),
                      onSelect: _edit,
                    );
                    final selection = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${l10n.purchaseSelectedProducts} (${lines.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: lines.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.inventory_2_outlined,
                                            size: 32,
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            l10n.purchaseNoLines,
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: lines.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final line = lines[index];
                                      return Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              line.product.name,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${l10n.purchaseQuantity}: ${line.quantity.display} · ${money.formatWithCode(line.cost)}',
                                            ),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    money.formatWithCode(
                                                      line.total,
                                                    ),
                                                    style: theme
                                                        .textTheme
                                                        .titleMedium,
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip:
                                                      l10n.purchaseEditLine,
                                                  onPressed: _busy
                                                      ? null
                                                      : () =>
                                                            _edit(line.product),
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip:
                                                      l10n.purchaseRemoveLine,
                                                  onPressed: _busy
                                                      ? null
                                                      : () => setState(
                                                          () => _lines.remove(
                                                            line.product.id,
                                                          ),
                                                        ),
                                                  icon: const Icon(Icons.close),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ],
                    );
                    if (narrow) {
                      return Column(
                        children: [
                          SizedBox(height: 250, child: browser),
                          const SizedBox(height: 16),
                          SizedBox(height: 250, child: selection),
                        ],
                      );
                    }
                    return SizedBox(
                      height: 280,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: browser),
                          const SizedBox(width: 16),
                          Expanded(child: selection),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.purchaseUpdateCost),
                  subtitle: Text(l10n.purchaseUpdateCostHint),
                  value: _updateCost,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _updateCost = value),
                ),
                if (_error != null || total == null)
                  Text(
                    _error ?? l10n.purchaseInvalidLine,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          Text(
            '${l10n.purchaseTotal}: ${total == null ? '—' : money.formatWithCode(total)}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton.icon(
            onPressed: _busy || _lines.isEmpty || total == null ? null : _save,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(l10n.purchaseConfirm),
          ),
        ],
      ),
    );
  }
}

/// Bounded search inside the receipt dialog, including out-of-stock products.
final class _ProductBrowser extends ConsumerStatefulWidget {
  const _ProductBrowser({
    required this.busy,
    required this.selected,
    required this.onSelect,
  });
  final bool busy;
  final Set<String> selected;
  final Future<void> Function(CatalogItem) onSelect;
  @override
  ConsumerState<_ProductBrowser> createState() => _ProductBrowserState();
}

final class _ProductBrowserState extends ConsumerState<_ProductBrowser> {
  String _search = '';
  int _offset = 0;
  Timer? _debounce;

  void _applySearch(String value) {
    _debounce?.cancel();
    if (!mounted || value.trim() == _search) {
      return;
    }
    setState(() {
      _search = value.trim();
      _offset = 0;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final query = CatalogPageQuery(
      scope: CatalogPageScope.live,
      search: _search,
      offset: _offset,
      limit: 30,
    );
    final page = ref.watch(catalogPageProvider(query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.purchaseBrowseProducts,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('purchase-product-search'),
          enabled: !widget.busy,
          maxLength: 120,
          decoration: InputDecoration(
            hintText: l10n.searchProducts,
            prefixIcon: const Icon(Icons.search),
            counterText: '',
          ),
          onChanged: (value) {
            _debounce?.cancel();
            _debounce = Timer(
              const Duration(milliseconds: 250),
              () => _applySearch(value),
            );
          },
          onSubmitted: _applySearch,
        ),
        const SizedBox(height: 4),
        Expanded(
          child: page.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(catalogPageProvider(query)),
                child: Text(l10n.purchaseLoadFailed),
              ),
            ),
            data: (result) => result.items.isEmpty
                ? Center(child: Text(l10n.purchaseEmpty))
                : ListView.builder(
                    itemCount: result.items.length,
                    itemBuilder: (context, index) {
                      final product = result.items[index];
                      final selected = widget.selected.contains(product.id);
                      final disabled =
                          widget.busy ||
                          (!selected &&
                              widget.selected.length >= PurchaseDraft.maxLines);
                      return ListTile(
                        title: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(product.barcode ?? product.unit.symbol),
                        trailing: IconButton(
                          key: Key('purchase-pick-${product.id}'),
                          tooltip: selected
                              ? l10n.purchaseEditLine
                              : l10n.purchaseAddProduct,
                          onPressed: disabled
                              ? null
                              : () => unawaited(widget.onSelect(product)),
                          icon: Icon(
                            selected
                                ? Icons.edit_outlined
                                : Icons.add_circle_outline,
                          ),
                        ),
                        onTap: disabled
                            ? null
                            : () => unawaited(widget.onSelect(product)),
                      );
                    },
                  ),
          ),
        ),
        if (page.asData != null && !widget.busy)
          CatalogPager(
            offset: _offset,
            limit: 30,
            total: page.asData!.value.total,
            onPrevious: () => setState(() => _offset -= 30),
            onNext: () => setState(() => _offset += 30),
          ),
      ],
    );
  }
}

final class _LineDialog extends StatefulWidget {
  const _LineDialog({required this.product, this.initial});
  final CatalogItem product;
  final PurchaseLine? initial;
  @override
  State<_LineDialog> createState() => _LineDialogState();
}

final class _LineDialogState extends State<_LineDialog> {
  late final _quantity = TextEditingController(
    text: widget.initial?.quantity.toDecimalString() ?? '1',
  );
  late final _cost = TextEditingController(
    text: (widget.initial?.cost ?? widget.product.cost)?.toDecimalString(),
  );
  bool _invalid = false;
  @override
  void dispose() {
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  PurchaseLine? _parse() {
    try {
      final line = PurchaseLine(
        product: widget.product,
        quantity: ExactQuantity.parse(_quantity.text, widget.product.unit),
        cost: Money.fromDecimal(
          _cost.text.trim().replaceAll(',', '.'),
          widget.product.price.currency,
        ),
      );
      if (line.total.minorUnits >= 0) {
        return line;
      }
    } on Object {
      return null;
    }
    return null;
  }

  void _save() {
    final line = _parse();
    if (line == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, line);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final line = _parse();
    return AlertDialog(
      title: Text(widget.product.name),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.purchaseLineHint, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              TextField(
                key: const Key('purchase-line-quantity'),
                controller: _quantity,
                autofocus: true,
                maxLength: 12,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: widget.product.unit != QuantityUnit.each,
                ),
                onChanged: (_) => setState(() => _invalid = false),
                decoration: InputDecoration(
                  labelText:
                      '${l10n.purchaseQuantity} (${widget.product.unit.symbol})',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('purchase-line-cost'),
                controller: _cost,
                maxLength: 24,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() => _invalid = false),
                decoration: InputDecoration(
                  labelText:
                      '${l10n.purchaseUnitCost} (${widget.product.price.currency.code})',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${l10n.purchaseLineTotal}: ${line == null ? '—' : MoneyDisplay.of(context).formatWithCode(line.total)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (_invalid)
                Text(
                  l10n.purchaseInvalidLine,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('purchase-line-save'),
          onPressed: _save,
          child: Text(
            widget.initial == null
                ? l10n.purchaseAddProduct
                : l10n.purchaseSave,
          ),
        ),
      ],
    );
  }
}
