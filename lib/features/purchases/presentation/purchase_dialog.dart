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
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final product = await showDialog<CatalogItem>(
      context: context,
      builder: (_) => const _ProductPicker(),
    );
    if (!mounted || product == null) {
      return;
    }
    await _edit(product);
  }

  Future<void> _edit(CatalogItem product) async {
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
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.purchaseReceive),
        content: SizedBox(
          width: 640,
          height: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.supplier.name, style: theme.textTheme.titleMedium),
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
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _busy || _lines.length >= PurchaseDraft.maxLines
                      ? null
                      : _add,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.purchaseAddProduct),
                ),
              ),
              Expanded(
                child: _lines.isEmpty
                    ? Center(child: Text(l10n.purchaseNoLines))
                    : ListView.separated(
                        itemCount: _lines.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final line = _lines.values.elementAt(index);
                          return ListTile(
                            title: Text(line.product.name),
                            subtitle: Text(
                              '${line.quantity.display} × ${money.formatWithCode(line.cost)}',
                            ),
                            onTap: _busy ? null : () => _edit(line.product),
                            trailing: IconButton(
                              tooltip: l10n.purchaseRemoveLine,
                              onPressed: _busy
                                  ? null
                                  : () => setState(
                                      () => _lines.remove(line.product.id),
                                    ),
                              icon: const Icon(Icons.close),
                            ),
                          );
                        },
                      ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.purchaseUpdateCost),
                subtitle: Text(l10n.purchaseUpdateCostHint),
                value: _updateCost,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _updateCost = value),
              ),
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.purchaseTotal,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    total == null ? '—' : money.formatWithCode(total),
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),
              if (_error != null || total == null)
                Text(
                  _error ?? l10n.purchaseInvalidLine,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: _busy || _lines.isEmpty || total == null ? null : _save,
            child: Text(l10n.purchaseConfirm),
          ),
        ],
      ),
    );
  }
}

final class _ProductPicker extends ConsumerStatefulWidget {
  const _ProductPicker();
  @override
  ConsumerState<_ProductPicker> createState() => _ProductPickerState();
}

final class _ProductPickerState extends ConsumerState<_ProductPicker> {
  String _search = '';
  int _offset = 0;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final page = ref.watch(
      catalogPageProvider(
        CatalogPageQuery(
          scope: CatalogPageScope.live,
          search: _search,
          offset: _offset,
          limit: 30,
        ),
      ),
    );
    return AlertDialog(
      title: Text(l10n.purchaseAddProduct),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              maxLength: 120,
              decoration: InputDecoration(
                labelText: l10n.purchaseSearch,
                counterText: '',
              ),
              onSubmitted: (value) => setState(() {
                _search = value.trim();
                _offset = 0;
              }),
            ),
            Expanded(
              child: page.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(child: Text(l10n.purchaseLoadFailed)),
                data: (result) => ListView.builder(
                  itemCount: result.items.length,
                  itemBuilder: (context, index) {
                    final product = result.items[index];
                    return ListTile(
                      title: Text(product.name),
                      subtitle: Text(product.barcode ?? product.unit.symbol),
                      onTap: () => Navigator.pop(context, product),
                    );
                  },
                ),
              ),
            ),
            if (page.asData != null)
              CatalogPager(
                offset: _offset,
                limit: 30,
                total: page.asData!.value.total,
                onPrevious: () => setState(() => _offset -= 30),
                onNext: () => setState(() => _offset += 30),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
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

  void _save() {
    try {
      final currency = widget.product.price.currency;
      // Canonical decimal entry with either decimal separator; no grouping.
      final line = PurchaseLine(
        product: widget.product,
        quantity: ExactQuantity.parse(_quantity.text, widget.product.unit),
        cost: Money.fromDecimal(
          _cost.text.trim().replaceAll(',', '.'),
          currency,
        ),
      );
      if (line.total.minorUnits >= 0) {
        Navigator.pop(context, line);
      }
    } on Object {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.product.name),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _quantity,
              autofocus: true,
              maxLength: 12,
              decoration: InputDecoration(
                labelText:
                    '${l10n.purchaseQuantity} (${widget.product.unit.symbol})',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cost,
              maxLength: 24,
              decoration: InputDecoration(
                labelText:
                    '${l10n.purchaseUnitCost} (${widget.product.price.currency.code})',
                counterText: '',
              ),
            ),
            if (_invalid)
              Text(
                l10n.purchaseInvalidLine,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.purchaseAddProduct)),
      ],
    );
  }
}
