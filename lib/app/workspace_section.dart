import '../features/access/domain/access_policy.dart';

enum WorkspaceSection {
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

AccessAction workspaceSectionAction(WorkspaceSection section) =>
    switch (section) {
      WorkspaceSection.sale => AccessAction.sell,
      WorkspaceSection.products ||
      WorkspaceSection.labels ||
      WorkspaceSection.inventory => AccessAction.manageCatalog,
      WorkspaceSection.purchases => AccessAction.managePurchases,
      WorkspaceSection.customers => AccessAction.manageCustomers,
      WorkspaceSection.history => AccessAction.readOperationalSales,
      WorkspaceSection.cash => AccessAction.openCloseCash,
      WorkspaceSection.expenses => AccessAction.manageExpenses,
      WorkspaceSection.reports => AccessAction.readProfitability,
      WorkspaceSection.promotions ||
      WorkspaceSection.taxes => AccessAction.managePromotionsAndTaxes,
      WorkspaceSection.appSettings => AccessAction.manageStoreSettings,
    };
