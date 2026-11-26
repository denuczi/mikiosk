import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/filters/history_filter_toolbar.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_history_filter.dart';

final class SalesHistoryFilters extends StatelessWidget {
  const SalesHistoryFilters({
    required this.onChanged,
    this.toolbarKey,
    this.viewState,
    super.key,
  });
  final GlobalKey<HistoryFilterToolbarState>? toolbarKey;
  final HistoryFilterViewState? viewState;
  final ValueChanged<SaleHistoryFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return HistoryFilterToolbar(
      key: toolbarKey,
      viewState: viewState,
      keyPrefix: 'sales-history',
      searchHint: l10n.salesSearchId,
      invalidSearchMessage: l10n.salesInvalidId,
      isValidSearch: (text) => SaleHistoryFilter(idPrefix: text).hasValidPrefix,
      onChanged: (search, bounds) => onChanged(
        SaleHistoryFilter(
          idPrefix: search,
          fromUtcMs: bounds.fromUtcMs,
          untilUtcMs: bounds.untilUtcMs,
        ),
      ),
    );
  }
}
