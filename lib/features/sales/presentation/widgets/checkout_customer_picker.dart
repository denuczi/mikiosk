import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/catalog_pager.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../customers/domain/customer.dart';

/// Bounded directory lookup and quick creation without leaving the checkout.
final class CheckoutCustomerPicker extends StatefulWidget {
  const CheckoutCustomerPicker({required this.repository, super.key});

  final CustomerRepository repository;

  @override
  State<CheckoutCustomerPicker> createState() => _CheckoutCustomerPickerState();
}

final class _CheckoutCustomerPickerState extends State<CheckoutCustomerPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  int _offset = 0;
  String _query = '';
  late Future<CustomerPage> _page = widget.repository.page('', 0);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _load(int offset) => setState(() {
    _offset = offset;
    _page = widget.repository.page(_query, offset);
  });

  void _changed(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      _query = value.trim();
      _load(0);
    });
  }

  Future<void> _create() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final name = await showDialog<String>(
        context: context,
        builder: (context) => const _QuickCustomerName(),
      );
      if (!mounted || name == null) return;
      final customer = await widget.repository.save(CustomerInput(name: name));
      if (mounted) Navigator.pop(context, customer);
    } on Object {
      if (mounted) setState(() => _error = l10n.customerSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.checkoutChooseCustomer),
        content: SizedBox(
          width: 520,
          height: 360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _search,
                maxLength: 254,
                enabled: !_busy,
                autofocus: true,
                onChanged: _changed,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.customerSearch,
                  counterText: '',
                ),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: FutureBuilder<CustomerPage>(
                  future: _page,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final page = snapshot.data;
                    if (page == null) {
                      return Center(
                        child: TextButton(
                          onPressed: () => _load(_offset),
                          child: Text(l10n.retry),
                        ),
                      );
                    }
                    if (page.items.isEmpty) {
                      return Center(child: Text(l10n.noSearchResults));
                    }
                    return Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            itemCount: page.items.length,
                            itemBuilder: (context, index) {
                              final customer = page.items[index];
                              final details = customer.details;
                              return ListTile(
                                title: Text(
                                  details.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  [
                                    details.identification,
                                    details.phone,
                                    '${l10n.customerOutstanding}: ${money.format(customer.balance)}',
                                  ].whereType<String>().join(' · '),
                                ),
                                onTap: _busy
                                    ? null
                                    : () => Navigator.pop(context, customer),
                              );
                            },
                          ),
                        ),
                        CatalogPager(
                          offset: _offset,
                          limit: customerPageSize,
                          total: page.total,
                          onPrevious: () => _load(_offset - customerPageSize),
                          onNext: () => _load(_offset + customerPageSize),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text(l10n.customerAdd),
          ),
        ],
      ),
    );
  }
}

final class _QuickCustomerName extends StatefulWidget {
  const _QuickCustomerName();

  @override
  State<_QuickCustomerName> createState() => _QuickCustomerNameState();
}

final class _QuickCustomerNameState extends State<_QuickCustomerName> {
  final _name = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      final input = CustomerInput(name: _name.text);
      Navigator.pop(context, input.name);
    } on FormatException {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.customerAdd),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: _name,
          autofocus: true,
          maxLength: 120,
          decoration: InputDecoration(
            labelText: l10n.customerName,
            errorText: _invalid ? l10n.customerInvalidDetails : null,
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.customerSave)),
      ],
    );
  }
}
