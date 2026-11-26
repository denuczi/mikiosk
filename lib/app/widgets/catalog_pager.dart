import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// A compact, accessible navigation bar shared by POS and product management.
final class CatalogPager extends StatelessWidget {
  const CatalogPager({
    required this.offset,
    required this.limit,
    required this.total,
    required this.onPrevious,
    required this.onNext,
    this.enabled = true,
    super.key,
  });

  final int offset;
  final int limit;
  final int total;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (total <= limit) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final current = (offset ~/ limit) + 1;
    final last = (total + limit - 1) ~/ limit;
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            key: const Key('catalog-page-previous'),
            onPressed: enabled && offset > 0 ? onPrevious : null,
            tooltip: l10n.catalogPreviousPage,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Semantics(
            liveRegion: true,
            child: Text(l10n.catalogPageLabel(current, last)),
          ),
          IconButton(
            key: const Key('catalog-page-next'),
            onPressed: enabled && offset + limit < total ? onNext : null,
            tooltip: l10n.catalogNextPage,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
