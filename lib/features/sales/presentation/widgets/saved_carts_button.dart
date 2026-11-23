import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';

/// Discreet workspace access to the parked carts, sized for the page header.
///
/// The owning header decides [compact] from the space it actually has, so the
/// action keeps a readable label on wide layouts and degrades to a badged icon
/// button on narrow or heavily scaled headers instead of wrapping or clipping.
final class SavedCartsButton extends StatelessWidget {
  const SavedCartsButton({
    required this.count,
    required this.selected,
    required this.busy,
    required this.compact,
    required this.onPressed,
    super.key,
  });

  final int count;
  final bool selected;
  final bool busy;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final label = count > 0 ? l10n.parkedDraftsCount(count) : l10n.parkedDrafts;
    if (compact) {
      return IconButton.outlined(
        key: const Key('show-parked-drafts'),
        tooltip: label,
        isSelected: selected,
        onPressed: busy ? null : onPressed,
        icon: Badge.count(
          count: count,
          isLabelVisible: count > 0,
          child: const Icon(Icons.inventory_2_outlined),
        ),
      );
    }
    return OutlinedButton.icon(
      key: const Key('show-parked-drafts'),
      onPressed: busy ? null : onPressed,
      style: selected
          ? OutlinedButton.styleFrom(
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHigh,
            )
          : null,
      icon: const Icon(Icons.inventory_2_outlined, size: 20),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
