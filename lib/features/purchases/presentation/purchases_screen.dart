import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/purchase.dart';
import 'purchase_dialog.dart';
import 'supplier_dialog.dart';

final class PurchasesViewState {
  bool _history = false;
  bool _archived = false;
  int _offset = 0;
  String _search = '';
}

final class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({
    required this.repository,
    required this.currency,
    this.viewState,
    super.key,
  });
  final PurchaseRepository repository;
  final Currency currency;
  final PurchasesViewState? viewState;
  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

final class _PurchasesScreenState extends State<PurchasesScreen> {
  bool _history = false;
  bool _archived = false;
  bool _busy = false;
  int _offset = 0;
  String _search = '';
  final _controller = TextEditingController();
  Timer? _debounce;
  late Future<List<Supplier>> _suppliers;
  late Future<List<PurchaseRecord>> _receipts;
  @override
  void initState() {
    super.initState();
    final state = widget.viewState;
    if (state != null) {
      _history = state._history;
      _archived = state._archived;
      _search = state._search.trim();
      _controller.text = state._search;
      _offset = state._offset;
    }
    _load();
  }

  @override
  void didUpdateWidget(covariant PurchasesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _offset = 0;
      _load();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final state = widget.viewState;
    if (state != null) {
      state._history = _history;
      state._archived = _archived;
      state._search = _controller.text;
      state._offset = _history || _controller.text.trim() == _search
          ? _offset
          : 0;
    }
    _controller.dispose();
    super.dispose();
  }

  void _applySearch(String value) {
    _debounce?.cancel();
    if (!mounted || _history || _busy || value.trim() == _search) {
      return;
    }
    setState(() {
      _search = value.trim();
      _offset = 0;
      _load();
    });
  }

  void _load() {
    // Only the visible tab performs a database read.
    _suppliers = _history
        ? Future.value(<Supplier>[])
        : widget.repository.suppliers(
            search: _search,
            offset: _offset,
            archived: _archived,
          );
    _receipts = _history
        ? widget.repository.history(offset: _offset)
        : Future.value(<PurchaseRecord>[]);
  }

  void _refresh() {
    if (mounted) {
      setState(_load);
    }
  }

  Future<void> _supplier(Supplier? supplier) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          SupplierDialog(repository: widget.repository, supplier: supplier),
    );
    if (changed == true) {
      _refresh();
    }
  }

  Future<void> _receive(Supplier supplier) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PurchaseDialog(
        repository: widget.repository,
        supplier: supplier,
        currency: widget.currency,
      ),
    );
    if (mounted && changed == true) {
      setState(() {
        _history = true;
        _offset = 0;
        _load();
      });
    }
  }

  Future<void> _archive(Supplier supplier) async {
    if (_busy) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await widget.repository.setArchived(supplier, !supplier.archived);
      if (mounted) {
        setState(() {
          _offset = 0;
          _load();
        });
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.purchaseSaveFailed)));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _details(PurchaseRecord record) async {
    final future = widget.repository.details(record.id);
    await showDialog<void>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        final money = MoneyDisplay.of(context);
        return AlertDialog(
          title: Text(record.supplier),
          content: SizedBox(
            width: 560,
            height: 400,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(record.reference.isEmpty ? record.id : record.reference),
                Text(
                  money.formatWithCode(record.total),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Divider(),
                Expanded(
                  child: FutureBuilder<List<ReceivedLine>>(
                    future: future,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text(l10n.purchaseLoadFailed));
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final lines = snapshot.data!;
                      return ListView.builder(
                        itemCount: lines.length,
                        itemBuilder: (context, index) {
                          final line = lines[index];
                          return ListTile(
                            title: Text(line.name),
                            subtitle: Text(
                              '${line.quantity.display} × ${money.formatWithCode(line.cost)}',
                            ),
                            trailing: Text(money.formatWithCode(line.total)),
                          );
                        },
                      );
                    },
                  ),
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
      },
    );
  }

  Widget _page<T>(Future<List<T>> future, Widget Function(T) row) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<List<T>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: OutlinedButton(
              onPressed: _refresh,
              child: Text(l10n.purchaseLoadFailed),
            ),
          );
        }
        final items = snapshot.data ?? <T>[];
        return Column(
          children: [
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        _history
                            ? l10n.purchaseNoHistory
                            : l10n.purchaseNoSuppliers,
                      ),
                    )
                  : ListView.separated(
                      key: PageStorageKey<String>(
                        _history
                            ? 'purchase-history-scroll'
                            : 'purchase-suppliers-scroll',
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: row(items[index]),
                      ),
                    ),
            ),
            if (_offset > 0 || items.length >= 30)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: l10n.catalogPreviousPage,
                    onPressed: _offset == 0 || _busy
                        ? null
                        : () => setState(() {
                            _offset -= 30;
                            _load();
                          }),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('${_offset ~/ 30 + 1}'),
                  IconButton(
                    tooltip: l10n.catalogNextPage,
                    onPressed: items.length < 30 || _busy
                        ? null
                        : () => setState(() {
                            _offset += 30;
                            _load();
                          }),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _supplierRow(Supplier supplier) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                supplier.name,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (supplier.reference.isNotEmpty) Text(supplier.reference),
              if (supplier.contact.isNotEmpty)
                Text(
                  supplier.contact,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          );
          final actions = Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!supplier.archived) ...[
                FilledButton.icon(
                  onPressed: _busy ? null : () => _receive(supplier),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(l10n.purchaseReceiveAction),
                ),
                IconButton(
                  tooltip: l10n.purchaseEditSupplier,
                  onPressed: _busy ? null : () => _supplier(supplier),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
              IconButton(
                tooltip: supplier.archived
                    ? l10n.purchaseRestore
                    : l10n.purchaseArchive,
                onPressed: _busy ? null : () => _archive(supplier),
                icon: Icon(
                  supplier.archived ? Icons.restore : Icons.archive_outlined,
                ),
              ),
            ],
          );
          final identity = Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.local_shipping_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(child: info),
            ],
          );
          if (constraints.maxWidth < 700) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [identity, const SizedBox(height: 12), actions],
            );
          }
          return Row(
            children: [
              Expanded(child: identity),
              const SizedBox(width: 12),
              actions,
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.purchasePageTitle,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(l10n.purchaseSubtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final tabs = Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.purchaseSuppliers),
                    selected: !_history,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _history = false;
                            _offset = 0;
                            _load();
                          }),
                  ),
                  ChoiceChip(
                    label: Text(l10n.purchaseHistory),
                    selected: _history,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _history = true;
                            _offset = 0;
                            _load();
                          }),
                  ),
                ],
              );
              final create = FilledButton.icon(
                onPressed: _busy ? null : () => _supplier(null),
                icon: const Icon(Icons.add),
                label: Text(l10n.purchaseNewSupplier),
              );
              if (_history) {
                return tabs;
              }
              if (constraints.maxWidth < 640) {
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [tabs, create],
                );
              }
              return Row(
                children: [
                  Expanded(child: tabs),
                  const SizedBox(width: 12),
                  create,
                ],
              );
            },
          ),
          if (!_history) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !_busy,
                    maxLength: 120,
                    decoration: InputDecoration(
                      hintText: l10n.purchaseSearchSupplier,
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
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(l10n.purchaseArchived),
                  selected: _archived,
                  onSelected: _busy
                      ? null
                      : (value) => setState(() {
                          _archived = value;
                          _offset = 0;
                          _load();
                        }),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: _history
                ? _page<PurchaseRecord>(_receipts, (record) {
                    final date = MaterialLocalizations.of(context)
                        .formatShortDate(
                          DateTime.fromMillisecondsSinceEpoch(
                            record.recordedAt,
                            isUtc: true,
                          ).toLocal(),
                        );
                    return ListTile(
                      title: Text(record.supplier),
                      subtitle: Text(
                        record.reference.isEmpty
                            ? date
                            : '$date · ${record.reference}',
                      ),
                      trailing: Text(money.formatWithCode(record.total)),
                      onTap: () => _details(record),
                    );
                  })
                : _page<Supplier>(_suppliers, _supplierRow),
          ),
        ],
      ),
    );
  }
}
