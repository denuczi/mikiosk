import '../../access/domain/access_policy.dart';
import '../../../app/documents/pdf_export_button.dart';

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
/// active. Its bounded query is disposed on exit.
final class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({
    required this.onOpenSale,
    required this.onOpenPurchases,
    this.viewState,
    super.key,
  });

  final Future<void> Function(BuildContext, String) onOpenSale;
  final Future<void> Function(BuildContext, Customer) onOpenPurchases;
  final CustomersViewState? viewState;

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

final class CustomersViewState {
  String _search = '';
  int _offset = 0;
  bool _archived = false;
}

final class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int _offset = 0;
  bool _dialogOpen = false;
  bool _archived = false;

  @override
  void initState() {
    super.initState();
    final state = widget.viewState;
    if (state != null) {
      _search.text = state._search;
      _query = state._search.trim();
      _offset = state._offset;
      _archived = state._archived;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final state = widget.viewState;
    if (state != null) {
      state._search = _search.text;
      state._offset = _query == _search.text.trim() ? _offset : 0;
      state._archived = _archived;
    }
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
            : CustomerDetailDialog(
                customer: customer,
                onOpenSale: widget.onOpenSale,
                onOpenPurchases: widget.onOpenPurchases,
              ),
      );
      if (mounted) {
        ref.invalidate(
          customerPageProvider((
            search: _query,
            offset: _offset,
            archived: _archived,
          )),
        );
      }
    } finally {
      if (mounted) setState(() => _dialogOpen = false);
    }
  }

  Future<void> _archive(CustomerPage page, {Customer? customer}) async {
    if (!ref
        .read(commercialAccessProvider)
        .allows(AccessAction.archiveCustomers)) {
      return;
    }
    if (_dialogOpen || _search.text.trim() != _query) return;
    final l10n = AppLocalizations.of(context)!;
    final search = _query;
    final archived = _archived;
    setState(() => _dialogOpen = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            archived
                ? l10n.customerRestore
                : customer == null
                ? l10n.customerArchiveAll
                : l10n.customerArchive,
          ),
          content: Text(
            archived
                ? customer!.details.name
                : '${customer?.details.name ?? l10n.customerCount(page.total)}\n\n${l10n.customerArchiveNotice}${customer == null ? '\n\n${l10n.customerArchiveAtomic}' : ''}',
          ),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                archived
                    ? l10n.customerRestore
                    : customer == null
                    ? l10n.customerArchiveAll
                    : l10n.customerArchive,
              ),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final repository = ref.read(customerRepositoryProvider);
      if (customer != null) {
        await repository.setArchived(customer, archived: !archived);
      } else {
        await repository.archiveAll(search, page.total, page.revision);
      }
      if (mounted) setState(() => _offset = 0);
    } on CustomerArchiveException catch (error) {
      if (mounted) {
        final message = switch (error.reason) {
          CustomerArchiveFailure.outstandingBalance =>
            customer == null
                ? l10n.customerArchiveBulkDebt
                : l10n.customerArchiveDebt,
          CustomerArchiveFailure.pendingCheckout =>
            customer == null
                ? l10n.customerArchiveBulkCheckout
                : l10n.customerArchiveCheckout,
          CustomerArchiveFailure.staleSelection => l10n.customerArchiveStale,
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.customerArchiveFailed)));
      }
    } finally {
      if (mounted) {
        ref.invalidate(customerPageProvider);
        setState(() => _dialogOpen = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final access = ref.watch(commercialAccessProvider);
    final canArchive = access.allows(AccessAction.archiveCustomers);
    final query = (search: _query, offset: _offset, archived: _archived);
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
              final add = FilledButton.icon(
                key: const Key('add-customer'),
                onPressed: _dialogOpen || _archived ? null : _open,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(l10n.customerAdd),
              );
              final action = Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (access.allows(AccessAction.exportBulkData))
                    PdfExportButton(
                      compact: true,
                      enabled: !_dialogOpen,
                      allLabel: l10n.pdfAllDirectory,
                      customerContacts: true,
                      load: (sources, all, contacts) => sources.customers(
                        ref.read(customerRepositoryProvider),
                        _search.text.trim(),
                        _archived,
                        all,
                        contacts: contacts,
                      ),
                    ),
                  add,
                ],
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
            enabled: !_dialogOpen,
            onChanged: _searchChanged,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.customerActive),
                selected: !_archived,
                onSelected: _dialogOpen
                    ? null
                    : (_) => setState(() {
                        _archived = false;
                        _offset = 0;
                      }),
              ),
              ChoiceChip(
                label: Text(l10n.customerArchived),
                selected: _archived,
                onSelected: _dialogOpen
                    ? null
                    : (_) => setState(() {
                        _archived = true;
                        _offset = 0;
                      }),
              ),
            ],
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.customerCount(page.total),
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            if (!_archived && canArchive)
                              TextButton.icon(
                                key: const Key('archive-all-customers'),
                                onPressed: _dialogOpen
                                    ? null
                                    : () => _archive(page),
                                icon: const Icon(Icons.archive_outlined),
                                label: Text(
                                  _query.isEmpty
                                      ? l10n.customerArchiveEveryone
                                      : l10n.customerArchiveAll,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          key: const PageStorageKey<String>('customers-scroll'),
                          child: ListView.separated(
                            key: ValueKey(query),
                            itemCount: page.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) => _CustomerRow(
                              customer: page.items[index],
                              onTap: _dialogOpen
                                  ? null
                                  : () => _open(page.items[index]),
                              onArchive: _dialogOpen || !canArchive
                                  ? null
                                  : () => _archive(
                                      page,
                                      customer: page.items[index],
                                    ),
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
  const _CustomerRow({
    required this.customer,
    required this.onTap,
    required this.onArchive,
  });
  final Customer customer;
  final VoidCallback? onTap;
  final VoidCallback? onArchive;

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
                      customer.balance.minorUnits == 0
                          ? l10n.customerNoDebt
                          : l10n.customerOutstanding,
                      style: theme.textTheme.labelSmall,
                      textAlign: TextAlign.end,
                    ),
                    if (customer.balance.minorUnits != 0)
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
              IconButton(
                key: Key('archive-customer-${customer.id}'),
                tooltip: customer.archived
                    ? l10n.customerRestore
                    : l10n.customerArchive,
                color: theme.colorScheme.onSurfaceVariant,
                onPressed: onArchive,
                icon: Icon(
                  customer.archived ? Icons.restore : Icons.archive_outlined,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
