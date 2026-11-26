import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/owner_approval_dialog.dart';
import 'widgets/filters/history_filter_toolbar.dart';
import 'widgets/commercial_activity_screen.dart';
import '../features/access/data/commercial_activity_repository.dart';
import 'workspace_access_controls.dart';
import 'widgets/workspace_session_menu.dart';
import '../features/access/domain/access_policy.dart';
import '../features/sales/presentation/pos_workspace_screen.dart';
import '../features/inventory/presentation/inventory_screen.dart';
import '../features/purchases/presentation/purchases_screen.dart';
import '../features/sales/presentation/sales_history_screen.dart';
import '../features/catalog/presentation/product_management_screen.dart';
import '../features/catalog/presentation/barcode_labels_screen.dart';
import '../features/customers/presentation/customers_screen.dart';
import '../features/customers/domain/customer.dart';
import '../features/sales/presentation/widgets/sale_detail_dialog.dart';
import '../features/sales/presentation/widgets/sale_return_dialog.dart';
import 'providers.dart';
import '../features/promotions/presentation/promotion_management_screen.dart';
import '../features/taxes/presentation/tax_management_screen.dart';
import '../features/settings/domain/store_configuration.dart';
import '../features/settings/presentation/store_profile_screen.dart';
import '../features/settings/presentation/store_currency_change_dialog.dart';
import '../features/app_settings/presentation/app_settings_screen.dart';
import '../l10n/generated/app_localizations.dart';
import 'design/pos_theme.dart';
import 'widgets/workspace_background.dart';
import 'widgets/mikiosk_brand.dart';
import '../features/cash/presentation/cash_screen.dart';
import '../features/expenses/presentation/expenses_screen.dart';
import '../features/reports/presentation/business_reports_screen.dart';
import '../features/reports/presentation/history_report_dialog.dart';
import '../features/sales/domain/sale_history_filter.dart';

/// Keeps the draft POS mounted while administrators maintain the catalog.
/// Switching sections must not dispose the draft cart or trigger checkout.
final class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({required this.store, super.key});

  final StoreConfiguration store;

  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

enum _WorkspaceSection {
  sale,
  products,
  labels,
  inventory,
  purchases,
  customers,
  history,
  cash,
  expenses,
  reports,
  promotions,
  taxes,
  appSettings,
}

AccessAction _sectionAction(_WorkspaceSection section) => switch (section) {
  _WorkspaceSection.sale => AccessAction.sell,
  _WorkspaceSection.products ||
  _WorkspaceSection.labels ||
  _WorkspaceSection.inventory => AccessAction.manageCatalog,
  _WorkspaceSection.purchases => AccessAction.managePurchases,
  _WorkspaceSection.customers => AccessAction.manageCustomers,
  _WorkspaceSection.history => AccessAction.readOperationalSales,
  _WorkspaceSection.cash => AccessAction.openCloseCash,
  _WorkspaceSection.expenses => AccessAction.manageExpenses,
  _WorkspaceSection.reports => AccessAction.readProfitability,
  _WorkspaceSection.promotions ||
  _WorkspaceSection.taxes => AccessAction.managePromotionsAndTaxes,
  _WorkspaceSection.appSettings => AccessAction.manageStoreSettings,
};

final class _WorkspaceShellState extends ConsumerState<WorkspaceShell> {
  _WorkspaceSection _selected = _WorkspaceSection.sale;
  final _posKey = GlobalKey<PosWorkspaceScreenState>();
  final _productView = ProductManagementViewState();
  final _historyView = HistoryFilterViewState();
  final _customersView = CustomersViewState();
  final _reportsView = BusinessReportViewState();
  bool _resumeReturnOpen = false;
  bool _activityOpen = false;
  bool _currencyDialogOpen = false;
  WorkspaceAccessControls? _accessControls;
  late final Future<bool> Function(bool) _prepareAccess = _readyForAccessChange;

  @override
  void initState() {
    super.initState();
    _accessControls = ref.read(workspaceAccessControlsProvider);
    _accessControls?.prepare = _prepareAccess;
  }

  Future<bool> _readyForAccessChange(bool automatic) async {
    if (!mounted ||
        (!automatic &&
            (ModalRoute.of(context)?.isCurrent != true ||
                _currencyDialogOpen))) {
      return false;
    }
    final ready = await _posKey.currentState?.readyForAccessChange(
      allowPendingCheckout: automatic,
    );
    return mounted &&
        ready == true &&
        (automatic || ModalRoute.of(context)?.isCurrent == true);
  }

  Future<void> _openAccount() async {
    final result = await _accessControls?.openAccount();
    if (mounted && result == false) _showAccessBusy();
  }

  Future<void> _lock() async {
    final result = await _accessControls?.lock();
    if (mounted && result == false) _showAccessBusy();
  }

  void _showAccessBusy() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.accessFinishOperation),
      ),
    );
  }

  @override
  void dispose() {
    if (identical(_accessControls?.prepare, _prepareAccess)) {
      _accessControls?.prepare = null;
    }
    super.dispose();
  }

  void _select(_WorkspaceSection section) {
    if (_selected == section ||
        !ref.read(commercialAccessProvider).allows(_sectionAction(section))) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (section == _WorkspaceSection.sale ||
        section == _WorkspaceSection.history) {
      ref.invalidate(cashAccessProvider);
    }
    setState(() => _selected = section);
  }

  void _openStoreProfile() {
    if (!ref
        .read(commercialAccessProvider)
        .allows(AccessAction.manageStoreSettings)) {
      return;
    }
    final repository = ref.read(storeProfileRepositoryProvider);
    final pickLogo = ref.read(storeLogoPickerProvider);
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WorkspaceBackground(
          child: StoreProfileScreen(
            repository: repository,
            pickLogo: pickLogo,
            onSaved: () {
              if (mounted) ref.invalidate(storeConfigurationProvider);
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openCurrencyChange() async {
    if (_currencyDialogOpen ||
        !ref
            .read(commercialAccessProvider)
            .allows(AccessAction.manageStoreSettings)) {
      return;
    }
    _currencyDialogOpen = true;
    try {
      final ready = await _posKey.currentState?.readyForCurrencyChange();
      if (!mounted ||
          !ref
              .read(commercialAccessProvider)
              .allows(AccessAction.manageStoreSettings)) {
        return;
      }
      if (ready != true || _selected != _WorkspaceSection.appSettings) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.currencyChangeDrafts),
          ),
        );
        return;
      }
      final changed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => StoreCurrencyChangeDialog(
          current: ref.read(countryPackProvider),
          packs: ref.read(countryPackCatalogProvider).packs,
          repository: ref.read(storeCurrencyChangeRepositoryProvider),
        ),
      );
      if (mounted && changed == true) {
        ref.invalidate(storeConfigurationProvider);
      }
    } finally {
      _currencyDialogOpen = false;
    }
  }

  Future<void> _resumeReturn(String saleId) async {
    final scope = ref.read(commercialAccessProvider);
    if (_resumeReturnOpen || !scope.allows(AccessAction.readOperationalSales)) {
      return;
    }
    _resumeReturnOpen = true;
    try {
      final repository = ref.read(saleReturnRepositoryProvider);
      final state = await repository.load(saleId);
      final attempt = await repository.pending(saleId);
      if (!mounted ||
          _selected != _WorkspaceSection.sale ||
          ModalRoute.of(context)?.isCurrent != true ||
          !scope.allows(AccessAction.readOperationalSales) ||
          attempt == null) {
        return;
      }
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => SaleReturnDialog(
          repository: repository,
          state: state,
          kind: attempt.plan.kind,
          attempt: attempt,
        ),
      );
    } on Object catch (error) {
      if (mounted && scope.allows(AccessAction.readOperationalSales)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              saleReturnError(AppLocalizations.of(context)!, error),
            ),
          ),
        );
      }
    } finally {
      _resumeReturnOpen = false;
      if (mounted) ref.invalidate(cashAccessProvider);
    }
  }

  Future<void> _openActivity() async {
    final scope = ref.read(commercialAccessProvider);
    if (_activityOpen || !scope.allows(AccessAction.manageAccess)) return;
    _activityOpen = true;
    try {
      final repository = CommercialActivityRepository(
        ref.read(appDatabaseProvider),
        scope,
      );
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => WorkspaceBackground(
            child: CommercialActivityScreen(repository: repository),
          ),
        ),
      );
    } finally {
      _activityOpen = false;
    }
  }

  Future<void> _openCustomerSale(BuildContext context, String saleId) async {
    final repository = ref.read(salesRepositoryProvider);
    await showDialog<void>(
      context: context,
      builder: (_) => SaleDetailDialog(
        repository: repository,
        storeId: widget.store.id,
        saleId: saleId,
        showProfitability: ref
            .read(commercialAccessProvider)
            .allows(AccessAction.readProfitability),
      ),
    );
  }

  void _openHistoryTotals(SaleHistoryFilter filter, String? customerId) {
    if (!ref
        .read(commercialAccessProvider)
        .allows(AccessAction.readProfitability)) {
      return;
    }
    final repository = ref.read(businessReportRepositoryProvider);
    showDialog<void>(
      context: context,
      builder: (_) => HistoryReportDialog(
        load: (request) => repository.history(
          filter,
          customerId: customerId,
          request: request,
        ),
      ),
    );
  }

  Future<void> _openCustomerPurchases(
    BuildContext context,
    Customer customer,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: SizedBox(
          width: 760,
          height: 620,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: IconButton(
                    tooltip: AppLocalizations.of(dialogContext)!.close,
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
              Expanded(
                child: SalesHistoryScreen(
                  storeId: widget.store.id,
                  customerId: customer.id,
                  customerName: customer.details.name,
                  onOpenTotals:
                      ref
                          .read(commercialAccessProvider)
                          .allows(AccessAction.readProfitability)
                      ? _openHistoryTotals
                      : null,
                  onOpenCash: () {
                    Navigator.of(dialogContext).pop();
                    _select(_WorkspaceSection.cash);
                  },
                  onOpenPos: () {
                    Navigator.of(dialogContext).pop();
                    _select(_WorkspaceSection.sale);
                  },
                  onOpenSettings:
                      ref
                          .read(commercialAccessProvider)
                          .allows(AccessAction.manageStoreSettings)
                      ? () {
                          Navigator.of(dialogContext).pop();
                          _select(_WorkspaceSection.appSettings);
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(commercialAccessProvider);
    final operator = access.actor;
    final approvalPrompt = ownerApprovalPrompt(
      context,
      access,
      ref.watch(ownerApprovalControllerProvider),
    );
    final allowed = _WorkspaceSection.values
        .where((section) => access.allows(_sectionAction(section)))
        .toSet();
    if (!allowed.contains(_WorkspaceSection.sale)) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.accessOperationDenied),
        ),
      );
    }
    final selected = allowed.contains(_selected)
        ? _selected
        : _WorkspaceSection.sale;
    return WorkspaceBackground(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showRail = constraints.maxWidth >= 1060;
          final expandedRail = constraints.maxWidth >= 1400;
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  if (showRail)
                    _WorkspaceRail(
                      expanded: expandedRail,
                      selected: selected,
                      onSelect: _select,
                      allowed: allowed,
                      sessionMenu: operator != null && _accessControls != null
                          ? WorkspaceSessionMenu(
                              operator: operator,
                              expanded: expandedRail,
                              onAccount: _openAccount,
                              onLock: _lock,
                            )
                          : null,
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        if (!showRail)
                          _CompactNavigation(
                            selected: selected,
                            onSelect: _select,
                            allowed: allowed,
                          ),
                        if (!showRail &&
                            operator != null &&
                            _accessControls != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: WorkspaceSessionMenu(
                                operator: operator,
                                expanded: true,
                                onAccount: _openAccount,
                                onLock: _lock,
                              ),
                            ),
                          ),
                        Expanded(
                          child: IndexedStack(
                            index: selected.index,
                            children: [
                              ExcludeFocus(
                                excluding: selected != _WorkspaceSection.sale,
                                child: PosWorkspaceScreen(
                                  key: _posKey,
                                  store: widget.store,
                                  active: selected == _WorkspaceSection.sale,
                                  onOpenCash: () =>
                                      _select(_WorkspaceSection.cash),
                                  onOpenHistory: () =>
                                      _select(_WorkspaceSection.history),
                                  onResumeReturn: _resumeReturn,
                                  onManageProducts: () =>
                                      _select(_WorkspaceSection.products),
                                ),
                              ),
                              if (selected == _WorkspaceSection.products)
                                ProductManagementScreen(
                                  active: true,
                                  viewState: _productView,
                                  onOpenLabels: () =>
                                      _select(_WorkspaceSection.labels),
                                )
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.labels)
                                BarcodeLabelsScreen(store: widget.store)
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.inventory)
                                InventoryScreen(deviceId: widget.store.deviceId)
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.purchases)
                                PurchasesScreen(
                                  repository: ref.watch(
                                    purchaseRepositoryProvider,
                                  ),
                                  currency: ref
                                      .watch(countryPackProvider)
                                      .currency,
                                )
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.customers)
                                CustomersScreen(
                                  viewState: _customersView,
                                  onOpenSale: _openCustomerSale,
                                  onOpenPurchases: _openCustomerPurchases,
                                )
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.history)
                                SalesHistoryScreen(
                                  storeId: widget.store.id,
                                  viewState: _historyView,
                                  onOpenTotals:
                                      access.allows(
                                        AccessAction.readProfitability,
                                      )
                                      ? _openHistoryTotals
                                      : null,
                                  onOpenCash: () =>
                                      _select(_WorkspaceSection.cash),
                                  onOpenSettings:
                                      access.allows(
                                        AccessAction.manageStoreSettings,
                                      )
                                      ? () => _select(
                                          _WorkspaceSection.appSettings,
                                        )
                                      : null,
                                  onOpenPos: () =>
                                      _select(_WorkspaceSection.sale),
                                )
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.cash)
                                CashScreen(
                                  allowManualMovements:
                                      access.allows(
                                        AccessAction.manualCashMovement,
                                      ) ||
                                      (approvalPrompt != null &&
                                          access.canRequest(
                                            AccessAction.manualCashMovement,
                                          )),
                                  approvalPrompt:
                                      access.canRequest(
                                        AccessAction.manualCashMovement,
                                      )
                                      ? approvalPrompt
                                      : null,
                                  allowExport: access.allows(
                                    AccessAction.exportBulkData,
                                  ),
                                  repository: ref.watch(cashRepositoryProvider),
                                  currency: ref
                                      .watch(countryPackProvider)
                                      .currency,
                                  onOpenSale: _openCustomerSale,
                                  onOpenPos: () =>
                                      _select(_WorkspaceSection.sale),
                                  onOpenHistory: () =>
                                      _select(_WorkspaceSection.history),
                                )
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.expenses)
                                ExpensesScreen(
                                  repository: ref.watch(
                                    expenseRepositoryProvider,
                                  ),
                                  currency: ref
                                      .watch(countryPackProvider)
                                      .currency,
                                )
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.reports)
                                BusinessReportsScreen(
                                  viewState: _reportsView,
                                  repository: ref.watch(
                                    businessReportRepositoryProvider,
                                  ),
                                  currency: ref
                                      .watch(countryPackProvider)
                                      .currency,
                                  onOpenHistory: () =>
                                      _select(_WorkspaceSection.history),
                                  onOpenInventory: () =>
                                      _select(_WorkspaceSection.inventory),
                                  onOpenCustomers: () =>
                                      _select(_WorkspaceSection.customers),
                                )
                              else
                                const SizedBox.shrink(),
                              // Delay promotion-provider subscription until this section is opened.
                              // Existing cart widget tests must not open SQLite unexpectedly.
                              if (selected == _WorkspaceSection.promotions)
                                const PromotionManagementScreen()
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.taxes)
                                const TaxManagementScreen()
                              else
                                const SizedBox.shrink(),
                              if (selected == _WorkspaceSection.appSettings)
                                AppSettingsScreen(
                                  onOpenStoreProfile: _openStoreProfile,
                                  onOpenCurrencyChange: _openCurrencyChange,
                                  onOpenAccess: _accessControls == null
                                      ? null
                                      : _openAccount,
                                  protectionEnabled: operator != null,
                                  onOpenActivity:
                                      access.allows(AccessAction.manageAccess)
                                      ? _openActivity
                                      : null,
                                )
                              else
                                const SizedBox.shrink(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

final class _WorkspaceRail extends StatefulWidget {
  const _WorkspaceRail({
    required this.expanded,
    required this.selected,
    required this.onSelect,
    required this.allowed,
    this.sessionMenu,
  });

  final Widget? sessionMenu;
  final Set<_WorkspaceSection> allowed;
  final bool expanded;
  final _WorkspaceSection selected;
  final ValueChanged<_WorkspaceSection> onSelect;
  @override
  State<_WorkspaceRail> createState() => _WorkspaceRailState();
}

final class _WorkspaceRailState extends State<_WorkspaceRail> {
  final _scrollController = ScrollController();
  bool get expanded => widget.expanded;
  _WorkspaceSection get selected => widget.selected;
  ValueChanged<_WorkspaceSection> get onSelect => widget.onSelect;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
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
                    if (widget.allowed.contains(_WorkspaceSection.sale)) ...[
                      _RailDestination(
                        label: l10n.pointOfSale,
                        icon: Icons.point_of_sale_rounded,
                        selected: selected == _WorkspaceSection.sale,
                        expanded: expanded,
                        key: const Key('nav-pos'),
                        onTap: () => onSelect(_WorkspaceSection.sale),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(
                      _WorkspaceSection.products,
                    )) ...[
                      _RailDestination(
                        label: l10n.productsSection,
                        icon: Icons.inventory_2_outlined,
                        selected: selected == _WorkspaceSection.products,
                        expanded: expanded,
                        key: const Key('nav-products'),
                        onTap: () => onSelect(_WorkspaceSection.products),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(_WorkspaceSection.labels)) ...[
                      _RailDestination(
                        label: l10n.labelsTitle,
                        icon: Icons.barcode_reader,
                        selected: selected == _WorkspaceSection.labels,
                        expanded: expanded,
                        key: const Key('nav-barcode-labels'),
                        onTap: () => onSelect(_WorkspaceSection.labels),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(
                      _WorkspaceSection.inventory,
                    )) ...[
                      _RailDestination(
                        label: l10n.inventoryTitle,
                        icon: Icons.swap_vert,
                        selected: selected == _WorkspaceSection.inventory,
                        expanded: expanded,
                        key: const Key('nav-inventory'),
                        onTap: () => onSelect(_WorkspaceSection.inventory),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(
                      _WorkspaceSection.purchases,
                    )) ...[
                      _RailDestination(
                        label: l10n.purchaseTitle,
                        icon: Icons.local_shipping_outlined,
                        selected: selected == _WorkspaceSection.purchases,
                        expanded: expanded,
                        key: const Key('nav-purchases'),
                        onTap: () => onSelect(_WorkspaceSection.purchases),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(
                      _WorkspaceSection.customers,
                    )) ...[
                      _RailDestination(
                        label: l10n.customersTitle,
                        icon: Icons.people_outline,
                        selected: selected == _WorkspaceSection.customers,
                        expanded: expanded,
                        key: const Key('nav-customers'),
                        onTap: () => onSelect(_WorkspaceSection.customers),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(_WorkspaceSection.history)) ...[
                      _RailDestination(
                        label: l10n.salesHistoryTitle,
                        icon: Icons.history,
                        selected: selected == _WorkspaceSection.history,
                        expanded: expanded,
                        key: const Key('nav-sales-history'),
                        onTap: () => onSelect(_WorkspaceSection.history),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(_WorkspaceSection.cash)) ...[
                      _RailDestination(
                        label: l10n.cashTitle,
                        icon: Icons.account_balance_wallet_outlined,
                        selected: selected == _WorkspaceSection.cash,
                        expanded: expanded,
                        key: const Key('nav-cash'),
                        onTap: () => onSelect(_WorkspaceSection.cash),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(
                      _WorkspaceSection.expenses,
                    )) ...[
                      _RailDestination(
                        label: l10n.expenseTitle,
                        icon: Icons.receipt_outlined,
                        selected: selected == _WorkspaceSection.expenses,
                        expanded: expanded,
                        key: const Key('nav-expenses'),
                        onTap: () => onSelect(_WorkspaceSection.expenses),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(_WorkspaceSection.reports)) ...[
                      _RailDestination(
                        label: l10n.reportTitle,
                        icon: Icons.bar_chart,
                        selected: selected == _WorkspaceSection.reports,
                        expanded: expanded,
                        key: const Key('nav-reports'),
                        onTap: () => onSelect(_WorkspaceSection.reports),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(
                      _WorkspaceSection.promotions,
                    )) ...[
                      _RailDestination(
                        label: l10n.promotionsTitle,
                        icon: Icons.local_offer_outlined,
                        selected: selected == _WorkspaceSection.promotions,
                        expanded: expanded,
                        key: const Key('nav-promotions'),
                        onTap: () => onSelect(_WorkspaceSection.promotions),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.allowed.contains(_WorkspaceSection.taxes)) ...[
                      _RailDestination(
                        label: l10n.taxesTitle,
                        icon: Icons.receipt_long_outlined,
                        selected: selected == _WorkspaceSection.taxes,
                        expanded: expanded,
                        key: const Key('nav-taxes'),
                        onTap: () => onSelect(_WorkspaceSection.taxes),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (widget.allowed.contains(_WorkspaceSection.appSettings)) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: SizedBox(
                width: double.infinity,
                child: _RailDestination(
                  label: l10n.appSettingsTitle,
                  icon: Icons.settings_outlined,
                  selected: selected == _WorkspaceSection.appSettings,
                  expanded: expanded,
                  key: const Key('nav-app-settings'),
                  onTap: () => onSelect(_WorkspaceSection.appSettings),
                ),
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

final class _CompactNavigation extends StatelessWidget {
  const _CompactNavigation({
    required this.selected,
    required this.onSelect,
    required this.allowed,
  });

  final Set<_WorkspaceSection> allowed;

  final _WorkspaceSection selected;
  final ValueChanged<_WorkspaceSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primary = <Widget>[
      const MikioskBrand(size: 44),
      const SizedBox(width: 12),
      Expanded(
        child: _CompactDestination(
          key: const Key('nav-pos'),
          label: l10n.pointOfSale,
          icon: Icons.point_of_sale_rounded,
          selected: selected == _WorkspaceSection.sale,
          onTap: () => onSelect(_WorkspaceSection.sale),
        ),
      ),
      if (allowed.contains(_WorkspaceSection.products)) ...[
        const SizedBox(width: 8),
        Expanded(
          child: _CompactDestination(
            key: const Key('nav-products'),
            label: l10n.productsSection,
            icon: Icons.inventory_2_outlined,
            selected: selected == _WorkspaceSection.products,
            onTap: () => onSelect(_WorkspaceSection.products),
          ),
        ),
      ],
    ];
    final destinations = <Widget>[
      if (allowed.contains(_WorkspaceSection.labels))
        IconButton(
          key: const Key('nav-barcode-labels'),
          tooltip: l10n.labelsTitle,
          isSelected: selected == _WorkspaceSection.labels,
          onPressed: () => onSelect(_WorkspaceSection.labels),
          icon: const Icon(Icons.barcode_reader),
        ),
      if (allowed.contains(_WorkspaceSection.inventory))
        IconButton(
          key: const Key('nav-inventory'),
          tooltip: l10n.inventoryTitle,
          isSelected: selected == _WorkspaceSection.inventory,
          onPressed: () => onSelect(_WorkspaceSection.inventory),
          icon: const Icon(Icons.swap_vert),
        ),
      if (allowed.contains(_WorkspaceSection.purchases))
        IconButton(
          key: const Key('nav-purchases'),
          tooltip: l10n.purchaseTitle,
          isSelected: selected == _WorkspaceSection.purchases,
          onPressed: () => onSelect(_WorkspaceSection.purchases),
          icon: const Icon(Icons.local_shipping_outlined),
        ),
      if (allowed.contains(_WorkspaceSection.customers))
        IconButton(
          key: const Key('nav-customers'),
          tooltip: l10n.customersTitle,
          isSelected: selected == _WorkspaceSection.customers,
          onPressed: () => onSelect(_WorkspaceSection.customers),
          icon: const Icon(Icons.people_outline),
        ),
      if (allowed.contains(_WorkspaceSection.history))
        IconButton(
          key: const Key('nav-sales-history'),
          tooltip: l10n.salesHistoryTitle,
          isSelected: selected == _WorkspaceSection.history,
          onPressed: () => onSelect(_WorkspaceSection.history),
          icon: const Icon(Icons.history),
        ),
      if (allowed.contains(_WorkspaceSection.cash))
        IconButton(
          key: const Key('nav-cash'),
          tooltip: l10n.cashTitle,
          isSelected: selected == _WorkspaceSection.cash,
          onPressed: () => onSelect(_WorkspaceSection.cash),
          icon: const Icon(Icons.account_balance_wallet_outlined),
        ),
      if (allowed.contains(_WorkspaceSection.expenses))
        IconButton(
          key: const Key('nav-expenses'),
          tooltip: l10n.expenseTitle,
          isSelected: selected == _WorkspaceSection.expenses,
          onPressed: () => onSelect(_WorkspaceSection.expenses),
          icon: const Icon(Icons.receipt_outlined),
        ),
      if (allowed.contains(_WorkspaceSection.reports))
        IconButton(
          key: const Key('nav-reports'),
          tooltip: l10n.reportTitle,
          isSelected: selected == _WorkspaceSection.reports,
          onPressed: () => onSelect(_WorkspaceSection.reports),
          icon: const Icon(Icons.bar_chart),
        ),
      if (allowed.contains(_WorkspaceSection.promotions))
        IconButton(
          key: const Key('nav-promotions'),
          tooltip: l10n.promotionsTitle,
          icon: const Icon(Icons.local_offer_outlined),
          isSelected: selected == _WorkspaceSection.promotions,
          onPressed: () => onSelect(_WorkspaceSection.promotions),
        ),
      if (allowed.contains(_WorkspaceSection.taxes))
        IconButton(
          key: const Key('nav-taxes'),
          tooltip: l10n.taxesTitle,
          icon: const Icon(Icons.receipt_long_outlined),
          isSelected: selected == _WorkspaceSection.taxes,
          onPressed: () => onSelect(_WorkspaceSection.taxes),
        ),
      if (allowed.contains(_WorkspaceSection.appSettings))
        IconButton(
          key: const Key('nav-app-settings'),
          tooltip: l10n.appSettingsTitle,
          isSelected: selected == _WorkspaceSection.appSettings,
          onPressed: () => onSelect(_WorkspaceSection.appSettings),
          icon: const Icon(Icons.settings_outlined),
        ),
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
