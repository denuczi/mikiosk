import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/quantity.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/catalog_models.dart';
import '../../domain/catalog_repository.dart';

final class ProductCostHistoryDialog extends StatefulWidget {
  const ProductCostHistoryDialog({
    required this.repository,
    required this.product,
    super.key,
  });

  final CatalogRepository repository;
  final CatalogItem product;

  @override
  State<ProductCostHistoryDialog> createState() =>
      _ProductCostHistoryDialogState();
}

typedef _HistoryRow = ({
  int id,
  Money? amount,
  QuantityUnit unit,
  int recordedAtUtcMs,
  bool isBaseline,
});

final class _ProductCostHistoryDialogState
    extends State<ProductCostHistoryDialog> {
  static const _pageSize = 30;
  final List<int?> _cursors = [null];
  bool _showCost = false;
  late Future<List<_HistoryRow>> _page = _load();

  Future<List<_HistoryRow>> _load() async {
    if (_showCost) {
      final entries = await widget.repository.costHistory(
        widget.product.id,
        beforeId: _cursors.last,
        limit: _pageSize + 1,
      );
      return [
        for (final e in entries)
          (
            id: e.id,
            amount: e.cost,
            unit: e.unit,
            recordedAtUtcMs: e.recordedAtUtcMs,
            isBaseline: false,
          ),
      ];
    }
    final entries = await widget.repository.priceHistory(
      widget.product.id,
      beforeId: _cursors.last,
      limit: _pageSize + 1,
    );
    return [
      for (final e in entries)
        (
          id: e.id,
          amount: e.price,
          unit: e.unit,
          recordedAtUtcMs: e.recordedAtUtcMs,
          isBaseline: e.isBaseline,
        ),
    ];
  }

  void _select(bool showCost) {
    if (_showCost == showCost) return;
    setState(() {
      _showCost = showCost;
      _cursors
        ..clear()
        ..add(null);
      _page = _load();
    });
  }

  void _next(int id) => setState(() {
    _cursors.add(id);
    _page = _load();
  });

  void _previous() => setState(() {
    _cursors.removeLast();
    _page = _load();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final display = MoneyDisplay.of(context);
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_jm();
    return AlertDialog(
      title: Text(l10n.productMonetaryHistory),
      content: SizedBox(
        width: 520,
        height: 410,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.product.name, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (cost, label) in [
                  (false, l10n.productPriceHistory),
                  (true, l10n.productCostHistory),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _showCost == cost,
                    selectedColor: theme.colorScheme.primary,
                    checkmarkColor: theme.colorScheme.onPrimary,
                    labelStyle: TextStyle(
                      color: _showCost == cost
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                    ),
                    onSelected: (_) => _select(cost),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<_HistoryRow>>(
                future: _page,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rows = snapshot.data;
                  if (rows == null) {
                    return Center(
                      child: TextButton(
                        onPressed: () => setState(() => _page = _load()),
                        child: Text(l10n.retry),
                      ),
                    );
                  }
                  if (rows.isEmpty) {
                    return Center(
                      child: Text(
                        _showCost
                            ? l10n.productCostHistoryEmpty
                            : l10n.productPriceHistoryEmpty,
                      ),
                    );
                  }
                  final items = rows.take(_pageSize).toList(growable: false);
                  return Column(
                    children: [
                      Expanded(
                        child: ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final entry = items[index];
                            final amount = entry.amount;
                            final unit = switch (entry.unit) {
                              QuantityUnit.each => l10n.unitEach,
                              QuantityUnit.kilogram => l10n.unitKilogram,
                              QuantityUnit.liter => l10n.unitLiter,
                            };
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                amount == null
                                    ? l10n.costUnknown
                                    : '${display.formatWithCode(amount)} / $unit',
                              ),
                              subtitle: Text(
                                [
                                  if (entry.isBaseline)
                                    l10n.productPriceBaseline,
                                  date.format(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      entry.recordedAtUtcMs,
                                      isUtc: true,
                                    ).toLocal(),
                                  ),
                                ].join(' · '),
                              ),
                            );
                          },
                        ),
                      ),
                      if (_cursors.length > 1 || rows.length > _pageSize)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: l10n.catalogPreviousPage,
                              onPressed: _cursors.length > 1 ? _previous : null,
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                            Text('${_cursors.length}'),
                            IconButton(
                              tooltip: l10n.catalogNextPage,
                              onPressed: rows.length > _pageSize
                                  ? () => _next(items.last.id)
                                  : null,
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                          ],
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
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
