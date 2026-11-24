import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/customer.dart';
import 'customer_detail_dialog.dart';
import 'customer_editor_dialog.dart';

/// The customer directory is mounted only while its navigation section is
/// active. Its bounded query and transient search state are disposed on exit.
final class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

final class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int _offset = 0;
  bool _dialogOpen = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      if (mounted) {
        setState(() {
          _query = text.trim();
          _offset = 0;
        });
      }
    });
  }

  Future<void> _open([Customer? customer]) async {
    if (_dialogOpen) return;
    setState(() => _dialogOpen = true);
    try {
      await showDialog<Customer>(
        context: context,
        barrierDismissible: false,
        builder: (context) => customer == null
            ? const CustomerEditorDialog()
            : CustomerDetailDialog(customer: customer),
      );
      if (mounted) {
        ref.invalidate(customerPageProvider((search: _query, offset: _offset)));
      }
    } finally {
      if (mounted) setState(() => _dialogOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final query = (search: _query, offset: _offset);
    final state = ref.watch(customerPageProvider(query));
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final heading = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.customersTitle,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l10n.customersSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );
              final action = FilledButton.icon(
                key: const Key('add-customer'),
                onPressed: _dialogOpen ? null : _open,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(l10n.customerAdd),
              );
              if (constraints.maxWidth <
                  580 * MediaQuery.textScalerOf(context).scale(1)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    heading,
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerRight, child: action),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: heading),
                  const SizedBox(width: 12),
                  action,
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          TextField(
            key: const Key('customer-search'),
            controller: _search,
            maxLength: 254,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.customerSearch,
              counterText: '',
            ),
            onChanged: _searchChanged,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: state.when(
              skipLoadingOnReload: false,
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.customerLoadFailed),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(customerPageProvider(query)),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
              data: (page) => page.items.isEmpty
                  ? Center(
                      child: Text(
                        _query.isEmpty
                            ? l10n.customerEmpty
                            : l10n.noSearchResults,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.customerCount(page.total),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.separated(
                            key: ValueKey(query),
                            itemCount: page.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) => _CustomerRow(
                              customer: page.items[index],
                              onTap: () => _open(page.items[index]),
                            ),
                          ),
                        ),
                        CatalogPager(
                          offset: _offset,
                          limit: customerPageSize,
                          total: page.total,
                          onPrevious: () =>
                              setState(() => _offset -= customerPageSize),
                          onNext: () =>
                              setState(() => _offset += customerPageSize),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _CustomerRow extends StatelessWidget {
  const _CustomerRow({required this.customer, required this.onTap});
  final Customer customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final contact = [
      customer.details.identification,
      customer.details.phone,
      customer.details.email,
    ].whereType<String>().join(' · ');
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: InkWell(
        key: Key('customer-${customer.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.person_outline,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.details.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (contact.isNotEmpty)
                      Text(
                        contact,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n.customerOutstanding,
                      style: theme.textTheme.labelSmall,
                      textAlign: TextAlign.end,
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        money.format(customer.balance),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
