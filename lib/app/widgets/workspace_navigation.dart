import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../design/pos_theme.dart';
import '../workspace_section.dart';
import 'mikiosk_brand.dart';

// Shared descriptors keep desktop and compact navigation in sync.
({String label, IconData icon, Key key}) _destination(
  WorkspaceSection section,
  AppLocalizations l10n,
) => switch (section) {
  WorkspaceSection.sale => (
    label: l10n.pointOfSale,
    icon: Icons.point_of_sale_rounded,
    key: const Key('nav-pos'),
  ),
  WorkspaceSection.products => (
    label: l10n.productsSection,
    icon: Icons.inventory_2_outlined,
    key: const Key('nav-products'),
  ),
  WorkspaceSection.labels => (
    label: l10n.labelsTitle,
    icon: Icons.barcode_reader,
    key: const Key('nav-barcode-labels'),
  ),
  WorkspaceSection.inventory => (
    label: l10n.inventoryTitle,
    icon: Icons.swap_vert,
    key: const Key('nav-inventory'),
  ),
  WorkspaceSection.purchases => (
    label: l10n.purchaseTitle,
    icon: Icons.local_shipping_outlined,
    key: const Key('nav-purchases'),
  ),
  WorkspaceSection.customers => (
    label: l10n.customersTitle,
    icon: Icons.people_outline,
    key: const Key('nav-customers'),
  ),
  WorkspaceSection.history => (
    label: l10n.salesHistoryTitle,
    icon: Icons.history,
    key: const Key('nav-sales-history'),
  ),
  WorkspaceSection.cash => (
    label: l10n.cashTitle,
    icon: Icons.account_balance_wallet_outlined,
    key: const Key('nav-cash'),
  ),
  WorkspaceSection.expenses => (
    label: l10n.expenseTitle,
    icon: Icons.receipt_outlined,
    key: const Key('nav-expenses'),
  ),
  WorkspaceSection.reports => (
    label: l10n.reportTitle,
    icon: Icons.bar_chart,
    key: const Key('nav-reports'),
  ),
  WorkspaceSection.promotions => (
    label: l10n.promotionsTitle,
    icon: Icons.local_offer_outlined,
    key: const Key('nav-promotions'),
  ),
  WorkspaceSection.taxes => (
    label: l10n.taxesTitle,
    icon: Icons.receipt_long_outlined,
    key: const Key('nav-taxes'),
  ),
  WorkspaceSection.appSettings => (
    label: l10n.appSettingsTitle,
    icon: Icons.settings_outlined,
    key: const Key('nav-app-settings'),
  ),
};

final class WorkspaceRail extends StatefulWidget {
  const WorkspaceRail({
    required this.expanded,
    required this.selected,
    required this.onSelect,
    required this.allowed,
    this.sessionMenu,
    super.key,
  });

  final Widget? sessionMenu;
  final Set<WorkspaceSection> allowed;
  final bool expanded;
  final WorkspaceSection selected;
  final ValueChanged<WorkspaceSection> onSelect;
  @override
  State<WorkspaceRail> createState() => _WorkspaceRailState();
}

final class _WorkspaceRailState extends State<WorkspaceRail> {
  final _scrollController = ScrollController();
  bool get expanded => widget.expanded;
  WorkspaceSection get selected => widget.selected;
  ValueChanged<WorkspaceSection> get onSelect => widget.onSelect;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget _railDestination(WorkspaceSection section, AppLocalizations l10n) {
    final destination = _destination(section, l10n);
    return _RailDestination(
      key: destination.key,
      label: destination.label,
      icon: destination.icon,
      selected: selected == section,
      expanded: expanded,
      onTap: () => onSelect(section),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: expanded ? 234 : 88,
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? 16 : 10,
        vertical: 25,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: expanded
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MikioskBrand(size: 44),
                if (expanded) ...[
                  const SizedBox(width: 10),
                  const Flexible(
                    child: Text(
                      'Mikiosk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: Scrollbar(
                key: const Key('workspace-rail-scrollbar'),
                controller: _scrollController,
                thickness: 5,
                thumbVisibility: false,
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: [
                    for (final section in WorkspaceSection.values)
                      if (section != WorkspaceSection.appSettings &&
                          widget.allowed.contains(section)) ...[
                        _railDestination(section, l10n),
                        if (section != WorkspaceSection.taxes)
                          const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
            ),
          ),
          if (widget.allowed.contains(WorkspaceSection.appSettings)) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: SizedBox(
                width: double.infinity,
                child: _railDestination(WorkspaceSection.appSettings, l10n),
              ),
            ),
          ],
          if (widget.sessionMenu != null) ...[
            const Divider(height: 20),
            widget.sessionMenu!,
          ],
        ],
      ),
    );
  }
}

final class _RailDestination extends StatelessWidget {
  const _RailDestination({
    required this.label,
    required this.icon,
    required this.selected,
    required this.expanded,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: selected ? PosPalette.selectionColor(context) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected
                      ? PosPalette.selectionInk(context)
                      : Theme.of(context).colorScheme.onSurface,
                ),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? PosPalette.selectionInk(context)
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

final class CompactWorkspaceNavigation extends StatelessWidget {
  const CompactWorkspaceNavigation({
    required this.selected,
    required this.onSelect,
    required this.allowed,
    super.key,
  });

  final Set<WorkspaceSection> allowed;

  final WorkspaceSection selected;
  final ValueChanged<WorkspaceSection> onSelect;

  Widget _primary(WorkspaceSection section, AppLocalizations l10n) {
    final destination = _destination(section, l10n);
    return _CompactDestination(
      key: destination.key,
      label: destination.label,
      icon: destination.icon,
      selected: selected == section,
      onTap: () => onSelect(section),
    );
  }

  Widget _secondary(WorkspaceSection section, AppLocalizations l10n) {
    final destination = _destination(section, l10n);
    return IconButton(
      key: destination.key,
      tooltip: destination.label,
      icon: Icon(destination.icon),
      isSelected: selected == section,
      onPressed: () => onSelect(section),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primary = <Widget>[
      const MikioskBrand(size: 44),
      const SizedBox(width: 12),
      Expanded(child: _primary(WorkspaceSection.sale, l10n)),
      if (allowed.contains(WorkspaceSection.products)) ...[
        const SizedBox(width: 8),
        Expanded(child: _primary(WorkspaceSection.products, l10n)),
      ],
    ];
    final destinations = <Widget>[
      for (final section in WorkspaceSection.values.skip(2))
        if (allowed.contains(section)) _secondary(section, l10n),
    ];
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final secondary = Wrap(
            spacing: 4,
            runSpacing: 4,
            children: destinations,
          );
          if (constraints.maxWidth < 860 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: primary),
                const SizedBox(height: 6),
                secondary,
              ],
            );
          }
          return Row(
            children: [...primary, const SizedBox(width: 8), secondary],
          );
        },
      ),
    );
  }
}

final class _CompactDestination extends StatelessWidget {
  const _CompactDestination({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? PosPalette.selectionColor(context)
        : Theme.of(context).scaffoldBackgroundColor,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? PosPalette.selectionInk(context)
                  : Theme.of(context).colorScheme.onSurface,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? PosPalette.selectionInk(context)
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
