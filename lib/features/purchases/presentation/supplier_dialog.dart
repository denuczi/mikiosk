import 'package:material_ui/material_ui.dart';

import '../../../core/data/uuid_v7_generator.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/purchase.dart';

final class SupplierDialog extends StatefulWidget {
  const SupplierDialog({required this.repository, this.supplier, super.key});
  final PurchaseRepository repository;
  final Supplier? supplier;
  @override
  State<SupplierDialog> createState() => _SupplierDialogState();
}

final class _SupplierDialogState extends State<SupplierDialog> {
  late final _name = TextEditingController(text: widget.supplier?.name);
  late final _contact = TextEditingController(text: widget.supplier?.contact);
  late final _reference = TextEditingController(
    text: widget.supplier?.reference,
  );
  final _id = const UuidV7Generator().next();
  bool _busy = false;
  bool _error = false;
  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      await widget.repository.saveSupplier(
        Supplier(
          id: widget.supplier?.id ?? _id,
          name: _name.text,
          contact: _contact.text,
          reference: _reference.text,
          revision: widget.supplier?.revision ?? 0,
        ),
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = true);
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
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(
          widget.supplier == null
              ? l10n.purchaseNewSupplier
              : l10n.purchaseEditSupplier,
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _name,
                  enabled: !_busy,
                  autofocus: true,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: l10n.purchaseSupplierName,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _reference,
                  enabled: !_busy,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: l10n.purchaseSupplierReference,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contact,
                  enabled: !_busy,
                  maxLines: 3,
                  maxLength: 240,
                  decoration: InputDecoration(
                    labelText: l10n.purchaseSupplierContact,
                    counterText: '',
                  ),
                ),
                if (_error)
                  Text(
                    l10n.purchaseSaveFailed,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(l10n.purchaseSave),
          ),
        ],
      ),
    );
  }
}
