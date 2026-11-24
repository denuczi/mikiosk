import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/stock_quantity.dart';
import '../domain/inventory_stock.dart';
import 'inventory_format.dart';

final class StockChangeDialog extends StatefulWidget {
  const StockChangeDialog({
    required this.product,
    required this.operation,
    required this.onSave,
    super.key,
  });
  final CatalogItem product;
  final InventoryStockOperation operation;
  final Future<void> Function(InventoryStockChange) onSave;

  @override
  State<StockChangeDialog> createState() => _StockChangeDialogState();
}

final class _StockChangeDialogState extends State<StockChangeDialog> {
  final _quantity = TextEditingController();
  final _reason = TextEditingController();
  bool _saving = false;
  bool _stale = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.operation == InventoryStockOperation.adjustment) {
      _quantity.text = StockQuantity.decimal(
        widget.product.stockSteps,
        widget.product.unit,
      );
    }
  }

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _stale) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final change = InventoryStockChange(
        product: widget.product,
        operation: widget.operation,
        quantity: _quantity.text,
        reason: _reason.text,
      );
      await widget.onSave(change);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on InventoryStockException catch (error) {
      if (!mounted) return;
      setState(() {
        _stale = error.code == InventoryStockError.stale;
        _error = switch (error.code) {
          InventoryStockError.invalidQuantity => l10n.invalidStock,
          InventoryStockError.invalidReason => l10n.inventoryInvalidReason,
          InventoryStockError.unchanged => l10n.inventoryUnchanged,
          InventoryStockError.stale => l10n.productChangedElsewhere,
          InventoryStockError.reserved => l10n.stockReserved,
        };
      });
    } catch (_) {
      if (mounted) setState(() => _error = l10n.catalogSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final product = widget.product;
    final receipt = widget.operation == InventoryStockOperation.receipt;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(receipt ? l10n.inventoryReceipt : l10n.inventoryAdjustment),
        content: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                product.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.productStock}: ${inventoryQuantity(context, product.stockSteps, product.unit)}',
              ),
              if (product.reservedSteps > 0)
                Text(
                  '${l10n.inventoryReserved}: ${inventoryQuantity(context, product.reservedSteps, product.unit)}',
                ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('inventory-quantity'),
                controller: _quantity,
                enabled: !_saving && !_stale,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: receipt
                      ? l10n.inventoryAddQuantity
                      : l10n.inventoryCountedStock,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('inventory-reason'),
                controller: _reason,
                enabled: !_saving && !_stale,
                maxLength: 240,
                decoration: InputDecoration(labelText: l10n.inventoryReason),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('inventory-save'),
            onPressed: _saving || _stale ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.inventorySave),
          ),
        ],
      ),
    );
  }
}
