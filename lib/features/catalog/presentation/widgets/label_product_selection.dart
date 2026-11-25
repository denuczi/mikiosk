import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/commerce_editor_dialog.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/barcode_labels.dart';
import '../../domain/catalog_models.dart';

final class LabelSelection {
  const LabelSelection(this.item, this.copies);
  final CatalogItem item;
  final int copies;
}

final class LabelPanel extends StatelessWidget {
  const LabelPanel({required this.title, required this.children, super.key});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

final class LabelProductSelection extends StatelessWidget {
  const LabelProductSelection({
    required this.rows,
    required this.enabled,
    required this.onCopies,
    required this.onRemove,
    super.key,
  });
  final List<LabelSelection> rows;
  final bool enabled;
  final void Function(LabelSelection, int) onCopies;
  final ValueChanged<LabelSelection> onRemove;

  Future<void> _editCopies(BuildContext context, LabelSelection row) async {
    final count = await showDialog<int>(
      context: context,
      builder: (_) => _LabelCountDialog(initial: row.copies),
    );
    if (context.mounted && count != null) {
      onCopies(row, count);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(l10n.labelsEmptySelection),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: ListView.separated(
        primary: false,
        shrinkWrap: true,
        itemCount: rows.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final row = rows[index];
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row.item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(
                row.item.barcode ?? l10n.labelsMissingCode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
          final controls = Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.labelsFewer,
                onPressed: enabled && row.copies > 1
                    ? () => onCopies(row, row.copies - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              TextButton(
                onPressed: enabled ? () => _editCopies(context, row) : null,
                child: Text('${row.copies}'),
              ),
              IconButton(
                tooltip: l10n.labelsMore,
                onPressed: enabled ? () => onCopies(row, row.copies + 1) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
              IconButton(
                tooltip: l10n.labelsRemove,
                onPressed: enabled ? () => onRemove(row) : null,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          );
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  constraints.maxWidth <
                      380 * MediaQuery.textScalerOf(context).scale(1)
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        details,
                        Align(
                          alignment: Alignment.centerRight,
                          child: controls,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: details),
                        controls,
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

final class _LabelCountDialog extends StatefulWidget {
  const _LabelCountDialog({required this.initial});
  final int initial;
  @override
  State<_LabelCountDialog> createState() => _LabelCountDialogState();
}

final class _LabelCountDialogState extends State<_LabelCountDialog> {
  late int? _count = widget.initial;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final count = _count;
    return CommerceEditorDialog(
      title: l10n.labelsCopies,
      maxWidth: 360,
      busy: false,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: count != null && count >= 1 && count <= maxLabelCopies
              ? () => Navigator.of(context).pop(count)
              : null,
          child: Text(l10n.labelsApply),
        ),
      ],
      children: [
        TextFormField(
          initialValue: '${widget.initial}',
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          onChanged: (value) => setState(() => _count = int.tryParse(value)),
        ),
      ],
    );
  }
}
