import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/inventory_history.dart';
import 'inventory_format.dart';
import 'inventory_list_layout.dart';

final class InventoryMovementRow extends StatelessWidget {
  const InventoryMovementRow({
    required this.entry,
    required this.compact,
    super.key,
  });

  final InventoryMovement entry;
  final bool compact;

  // A baseline is an observation, not a historical receipt. Neither a
  // baseline nor a new product opening has a prior stock in the ledger.
  bool get _observation =>
      entry.kind == InventoryMovementKind.baseline ||
      entry.kind == InventoryMovementKind.opening;

  String _quantity(BuildContext context, int steps) =>
      inventoryQuantity(context, steps, entry.unit, compact: true);

  String _change(BuildContext context) => _observation
      ? '—'
      : '${entry.deltaSteps > 0 ? '+' : ''}${_quantity(context, entry.deltaSteps)}';

  String _previous(BuildContext context) =>
      _observation ? '—' : _quantity(context, entry.previousSteps);

  void _details(BuildContext context, String timestamp) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.inventoryMovementDetails),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                entry.productName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(inventoryKindLabel(l10n, entry.kind)),
              Text(timestamp, style: InventoryListLayout.muted(context)),
              const SizedBox(height: 16),
              // AlertDialog queries intrinsic dimensions; avoid LayoutBuilder here.
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  InventoryValue(
                    label: l10n.inventoryPrevious,
                    value: _previous(context),
                    compact: true,
                  ),
                  InventoryValue(
                    label: l10n.inventoryVariation,
                    value: _change(context),
                    compact: true,
                  ),
                  InventoryValue(
                    label: l10n.inventoryResult,
                    value: _quantity(context, entry.resultingSteps),
                    compact: true,
                    emphasized: true,
                  ),
                ],
              ),
              if (_observation) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.inventoryObservationHint,
                  style: InventoryListLayout.muted(context),
                ),
              ],
              if (entry.reason != null ||
                  entry.kind == InventoryMovementKind.adjustment) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.inventoryReason,
                  style: InventoryListLayout.muted(context),
                ),
                SelectableText(entry.reason ?? l10n.inventoryNoReason),
              ],
              if (entry.saleId case final saleId?) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.inventorySaleReference,
                  style: InventoryListLayout.muted(context),
                ),
                SelectableText(saleId),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final time = DateTime.fromMillisecondsSinceEpoch(
      entry.recordedAtUtcMs,
      isUtc: true,
    ).toLocal();
    final dateText = DateFormat.yMMMd(locale).format(time);
    final timeText = DateFormat.jm(locale).format(time);
    final timestamp = '$dateText · $timeText';
    final type = inventoryKindLabel(l10n, entry.kind);
    final reason = entry.reason == null
        ? (entry.kind == InventoryMovementKind.adjustment
              ? l10n.inventoryNoReason
              : null)
        : '${l10n.inventoryReason}: ${entry.reason}';
    final product = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entry.productName,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          type,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (reason != null) ...[
          const SizedBox(height: 3),
          Text(
            reason,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: InventoryListLayout.muted(context),
          ),
        ],
      ],
    );
    final previous = InventoryValue(
      label: l10n.inventoryPrevious,
      value: _previous(context),
      compact: compact,
    );
    final change = InventoryValue(
      label: l10n.inventoryVariation,
      value: _change(context),
      compact: compact,
      emphasized: !_observation,
    );
    final result = InventoryValue(
      label: l10n.inventoryResult,
      value: _quantity(context, entry.resultingSteps),
      compact: compact,
      emphasized: true,
    );
    final date = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(dateText, style: theme.textTheme.bodyMedium),
        Text(timeText, style: InventoryListLayout.muted(context)),
      ],
    );
    final details = IconButton(
      key: Key('inventory-movement-${entry.id}'),
      tooltip: l10n.inventoryMovementDetails,
      onPressed: () => _details(context, timestamp),
      icon: const Icon(Icons.chevron_right),
    );
    return InventoryListRow(
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: product),
                    details,
                  ],
                ),
                const SizedBox(height: 12),
                InventoryCompactValues(values: [previous, change, result]),
                const SizedBox(height: 8),
                Text(timestamp, style: InventoryListLayout.muted(context)),
              ],
            )
          : InventoryColumns(
              flex: InventoryListLayout.historyColumns,
              cells: [
                product,
                previous,
                change,
                result,
                date,
                Align(alignment: Alignment.centerRight, child: details),
              ],
            ),
    );
  }
}
