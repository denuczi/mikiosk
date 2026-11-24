import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/customer.dart';

/// Owns the form state for one customer. A busy dialog cannot be dismissed.
final class CustomerEditorDialog extends ConsumerStatefulWidget {
  const CustomerEditorDialog({this.customer, super.key});
  final Customer? customer;

  @override
  ConsumerState<CustomerEditorDialog> createState() =>
      _CustomerEditorDialogState();
}

final class _CustomerEditorDialogState
    extends ConsumerState<CustomerEditorDialog> {
  late final _name = TextEditingController(text: widget.customer?.details.name);
  late final _identification = TextEditingController(
    text: widget.customer?.details.identification,
  );
  late final _address = TextEditingController(
    text: widget.customer?.details.address,
  );
  late final _phone = TextEditingController(
    text: widget.customer?.details.phone,
  );
  late final _email = TextEditingController(
    text: widget.customer?.details.email,
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _identification.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final details = CustomerInput(
        name: _name.text,
        identification: _identification.text,
        address: _address.text,
        phone: _phone.text,
        email: _email.text,
      );
      final saved = await ref
          .read(customerRepositoryProvider)
          .save(details, existing: widget.customer);
      if (mounted) Navigator.pop(context, saved);
    } on FormatException {
      if (mounted) setState(() => _error = l10n.customerInvalidDetails);
    } on Object {
      if (mounted) setState(() => _error = l10n.customerSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    int limit, {
    TextInputType? keyboardType,
    bool autofocus = false,
  }) => TextField(
    controller: controller,
    enabled: !_busy,
    autofocus: autofocus,
    keyboardType: keyboardType,
    maxLength: limit,
    decoration: InputDecoration(labelText: label, counterText: ''),
    textInputAction: TextInputAction.next,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(
          widget.customer == null ? l10n.customerAdd : l10n.customerEdit,
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field(_name, l10n.customerName, 120, autofocus: true),
                const SizedBox(height: 16),
                Text(
                  l10n.customerOptionalDetails,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 12),
                _field(_identification, l10n.customerIdentification, 80),
                const SizedBox(height: 12),
                _field(_address, l10n.customerAddress, 240),
                const SizedBox(height: 12),
                _field(
                  _phone,
                  l10n.customerPhone,
                  60,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                _field(
                  _email,
                  l10n.customerEmail,
                  254,
                  keyboardType: TextInputType.emailAddress,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(l10n.customerSave),
          ),
        ],
      ),
    );
  }
}
