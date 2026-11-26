import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/owner_approval_dialog.dart';
import 'widgets/commercial_activity_screen.dart';
import '../features/access/data/commercial_activity_repository.dart';
import 'workspace_access_controls.dart';
import 'workspace_section.dart';
import 'widgets/workspace_navigation.dart';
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
import 'widgets/workspace_background.dart';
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

final class _WorkspaceShellState extends ConsumerState<WorkspaceShell> {
  WorkspaceSection _selected = WorkspaceSection.sale;
  final _posKey = GlobalKey<PosWorkspaceScreenState>();
  final _productView = ProductManagementViewState();
  final _historyView = SalesHistoryViewState();
  final _customersView = CustomersViewState();
  final _reportsView = BusinessReportViewState();
  final _expensesView = ExpensesViewState();
  final _purchasesView = PurchasesViewState();
  final _inventoryView = InventoryViewState();
  final _labelsView = BarcodeLabelsViewState();
  final _sessionScroll = PageStorageBucket();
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

  void _select(WorkspaceSection section) {
    if (_selected == section ||
        !ref
            .read(commercialAccessProvider)
            .allows(workspaceSectionAction(section))) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (section == WorkspaceSection.sale ||
        section == WorkspaceSection.history) {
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
      if (ready != true || _selected != WorkspaceSection.appSettings) {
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
          _selected != WorkspaceSection.sale ||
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
                    _select(WorkspaceSection.cash);
                  },
                  onOpenPos: () {
                    Navigator.of(dialogContext).pop();
                    _select(WorkspaceSection.sale);
                  },
                  onOpenSettings:
                      ref
                          .read(commercialAccessProvider)
                          .allows(AccessAction.manageStoreSettings)
                      ? () {
                          Navigator.of(dialogContext).pop();
                          _select(WorkspaceSection.appSettings);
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
    final allowed = WorkspaceSection.values
        .where((section) => access.allows(workspaceSectionAction(section)))
        .toSet();
    if (!allowed.contains(WorkspaceSection.sale)) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.accessOperationDenied),
        ),
      );
    }
    final selected = allowed.contains(_selected)
        ? _selected
        : WorkspaceSection.sale;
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
                    WorkspaceRail(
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
                          CompactWorkspaceNavigation(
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
                          child: PageStorage(
                            bucket: _sessionScroll,
                            child: IndexedStack(
                              index: selected.index,
                              children: [
                                ExcludeFocus(
                                  excluding: selected != WorkspaceSection.sale,
                                  child: PosWorkspaceScreen(
                                    key: _posKey,
                                    store: widget.store,
                                    active: selected == WorkspaceSection.sale,
                                    onOpenCash: () =>
                                        _select(WorkspaceSection.cash),
                                    onOpenHistory: () =>
                                        _select(WorkspaceSection.history),
                                    onResumeReturn: _resumeReturn,
                                    onManageProducts: () =>
                                        _select(WorkspaceSection.products),
                                  ),
                                ),
                                if (selected == WorkspaceSection.products)
                                  ProductManagementScreen(
                                    active: true,
                                    viewState: _productView,
                                    onOpenLabels: () =>
                                        _select(WorkspaceSection.labels),
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.labels)
                                  BarcodeLabelsScreen(
                                    store: widget.store,
                                    viewState: _labelsView,
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.inventory)
                                  InventoryScreen(
                                    deviceId: widget.store.deviceId,
                                    viewState: _inventoryView,
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.purchases)
                                  PurchasesScreen(
                                    viewState: _purchasesView,
                                    repository: ref.watch(
                                      purchaseRepositoryProvider,
                                    ),
                                    currency: ref
                                        .watch(countryPackProvider)
                                        .currency,
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.customers)
                                  CustomersScreen(
                                    viewState: _customersView,
                                    onOpenSale: _openCustomerSale,
                                    onOpenPurchases: _openCustomerPurchases,
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.history)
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
                                        _select(WorkspaceSection.cash),
                                    onOpenSettings:
                                        access.allows(
                                          AccessAction.manageStoreSettings,
                                        )
                                        ? () => _select(
                                            WorkspaceSection.appSettings,
                                          )
                                        : null,
                                    onOpenPos: () =>
                                        _select(WorkspaceSection.sale),
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.cash)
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
                                    repository: ref.watch(
                                      cashRepositoryProvider,
                                    ),
                                    currency: ref
                                        .watch(countryPackProvider)
                                        .currency,
                                    onOpenSale: _openCustomerSale,
                                    onOpenPos: () =>
                                        _select(WorkspaceSection.sale),
                                    onOpenHistory: () =>
                                        _select(WorkspaceSection.history),
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.expenses)
                                  ExpensesScreen(
                                    viewState: _expensesView,
                                    repository: ref.watch(
                                      expenseRepositoryProvider,
                                    ),
                                    currency: ref
                                        .watch(countryPackProvider)
                                        .currency,
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.reports)
                                  BusinessReportsScreen(
                                    viewState: _reportsView,
                                    repository: ref.watch(
                                      businessReportRepositoryProvider,
                                    ),
                                    currency: ref
                                        .watch(countryPackProvider)
                                        .currency,
                                    onOpenHistory: () =>
                                        _select(WorkspaceSection.history),
                                    onOpenInventory: () =>
                                        _select(WorkspaceSection.inventory),
                                    onOpenCustomers: () =>
                                        _select(WorkspaceSection.customers),
                                  )
                                else
                                  const SizedBox.shrink(),
                                // Delay promotion-provider subscription until this section is opened.
                                // Existing cart widget tests must not open SQLite unexpectedly.
                                if (selected == WorkspaceSection.promotions)
                                  const PromotionManagementScreen()
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.taxes)
                                  const TaxManagementScreen()
                                else
                                  const SizedBox.shrink(),
                                if (selected == WorkspaceSection.appSettings)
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
