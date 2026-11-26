import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_access_controls.dart';

import '../core/data/app_database.dart';
import '../features/access/domain/commercial_access.dart';
import '../features/access/presentation/access_controller.dart';
import '../core/data/app_storage.dart';
import '../core/data/system_clock.dart';
import '../core/data/uuid_v7_generator.dart';
import '../core/domain/money.dart';
import '../core/presentation/pos_sound.dart';
import '../features/app_settings/presentation/app_preferences_controller.dart';
import '../features/catalog/data/drift_catalog_repository.dart';
import '../features/catalog/data/drift_bulk_catalog_repository.dart';
import '../features/catalog/domain/bulk_catalog.dart';
import '../features/catalog/data/file_selector_product_image_picker.dart';
import '../features/catalog/data/product_image_store.dart';
import '../features/catalog/domain/barcode_labels.dart';
import '../features/catalog/domain/catalog_commands.dart';
import '../features/catalog/domain/catalog_models.dart';
import '../features/catalog/domain/catalog_repository.dart';
import '../features/catalog/domain/product_image_picker.dart';
import '../features/customers/data/drift_customer_repository.dart';
import '../features/customers/domain/customer.dart';
import '../features/inventory/data/drift_inventory_history_repository.dart';
import '../features/inventory/data/drift_inventory_stock_repository.dart';
import '../features/inventory/domain/inventory_history.dart';
import '../features/inventory/domain/inventory_stock.dart';
import '../features/regional/domain/country_pack.dart';
import '../features/regional/domain/country_pack_catalog.dart';
import '../features/sales/data/drift_draft_repository.dart';
import '../features/sales/data/drift_sales_repository.dart';
import '../features/sales/data/drift_sale_return_repository.dart';
import '../features/sales/domain/sale_return.dart';
import '../features/sales/domain/checkout_attempt.dart';
import '../features/sales/domain/saved_draft.dart';
import '../features/sales/domain/sales_repository.dart';
import '../features/promotions/data/drift_promotion_repository.dart';
import '../features/promotions/domain/promotion_commands.dart';
import '../features/promotions/domain/promotion_repository.dart';
import '../features/promotions/domain/promotion_rule.dart';
import '../features/taxes/data/drift_tax_repository.dart';
import '../features/taxes/domain/tax_commands.dart';
import '../features/taxes/domain/tax_repository.dart';
import '../features/taxes/domain/tax_rule.dart';
import '../features/settings/data/drift_store_configuration_repository.dart';
import '../features/settings/data/drift_store_profile_repository.dart';
import '../features/settings/data/drift_store_currency_change_repository.dart';
import '../features/settings/domain/store_currency_change.dart';
import '../features/settings/data/store_logo_picker.dart';
import '../features/settings/domain/store_profile.dart';
import '../features/settings/domain/initialize_store.dart';
import '../features/settings/domain/store_configuration.dart';
import '../features/settings/domain/store_configuration_repository.dart';
import '../features/cash/data/drift_cash_repository.dart';
import '../features/cash/domain/cash_session.dart';
import '../features/expenses/data/drift_expense_repository.dart';
import '../features/expenses/domain/expense.dart';
import '../features/reports/data/drift_business_report_repository.dart';
import '../features/reports/domain/business_report.dart';
import '../features/purchases/domain/purchase.dart';
import '../features/purchases/data/drift_purchase_repository.dart';

/// The production host always overrides this; isolated widget tests retain
/// explicit legacy access.
final commercialAccessProvider = Provider<CommercialAccess>(
  (ref) => const CommercialAccess.unprotected(),
);

/// The production host supplies the authenticated controller.
final ownerApprovalControllerProvider = Provider<AccessController?>(
  (ref) => null,
);

final workspaceAccessControlsProvider = Provider<WorkspaceAccessControls?>(
  (ref) => null,
);

/// Widgets/tests without a real bootstrap use an in-memory preference store.
/// main.dart overrides this provider with a disk-backed controller.
final appPreferencesControllerProvider = Provider<AppPreferencesController>((
  ref,
) {
  final controller = AppPreferencesController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// One feedback channel per application, without an audio player per widget.
final posSoundProvider = Provider<PosSound>((ref) {
  final sound = PosSound();
  ref.onDispose(sound.dispose);
  return sound;
});

/// Bootstrap retains the legacy generic profile alongside monetary choices.
final countryPackCatalogProvider = Provider<CountryPackCatalog>(
  (ref) => throw StateError('Country packs were not loaded at startup'),
);

/// Resolve from the persisted store, not from the UI language or OS locale.
final countryPackProvider = Provider<CountryPack>((ref) {
  final catalog = ref.watch(countryPackCatalogProvider);
  final store = ref.watch(storeConfigurationProvider).requireValue;
  if (store == null) throw StateError('The store must be configured first');
  return catalog.resolve(
    store.countryPackId,
    store.countryPackVersion,
    store.currencyCode,
  );
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// The production host shares this initialization across session containers.
/// Standalone widgets still obtain an independent store through this provider.
final productImageStoreProvider = FutureProvider<ProductImageStore>(
  (ref) => prepareProductImageStore(ref.watch(appDatabaseProvider)),
);

Future<ProductImageStore> prepareProductImageStore(AppDatabase database) async {
  final baseDirectory = await resolveAppStorageDirectory();
  final store = ProductImageStore(baseDirectory: baseDirectory);
  try {
    final rows = await database
        .customSelect(
          'SELECT DISTINCT image_path FROM catalog_products WHERE image_path IS NOT NULL',
        )
        .get();
    // Include archived products. Finish cleanup before publishing the store so
    // an import cannot race the snapshot. Storage changes require a restart.
    await store.sweepOrphans(
      rows
          .map((row) => row.readNullable<String>('image_path'))
          .whereType<String>()
          .toSet(),
    );
  } catch (_) {
    // Cleanup is best effort and must not hide otherwise usable images.
  }
  return store;
}

final productImagePickerProvider = Provider<ProductImagePicker>(
  (ref) => const FileSelectorProductImagePicker(),
);

final storeConfigurationRepositoryProvider =
    Provider<StoreConfigurationRepository>(
      (ref) => DriftStoreConfigurationRepository(
        ref.watch(appDatabaseProvider),
        access: ref.watch(commercialAccessProvider),
      ),
    );

final storeProfileRepositoryProvider = Provider<StoreProfileRepository>(
  (ref) => DriftStoreProfileRepository(
    ref.watch(appDatabaseProvider),
    const SystemClock(),
    access: ref.watch(commercialAccessProvider),
  ),
);

final storeCurrencyChangeRepositoryProvider =
    Provider<StoreCurrencyChangeRepository>(
      (ref) => DriftStoreCurrencyChangeRepository(
        ref.watch(appDatabaseProvider),
        ref.watch(countryPackCatalogProvider),
        const SystemClock(),
        access: ref.watch(commercialAccessProvider),
      ),
    );

final storeLogoPickerProvider = Provider<StoreLogoPicker>(
  (ref) => pickStoreLogo,
);

final storeConfigurationProvider = FutureProvider<StoreConfiguration?>(
  (ref) => ref.watch(storeConfigurationRepositoryProvider).load(),
);

final initializeStoreProvider = Provider.family<InitializeStore, CountryPack>((
  ref,
  pack,
) {
  return InitializeStore(
    repository: ref.watch(storeConfigurationRepositoryProvider),
    clock: const SystemClock(),
    ids: const UuidV7Generator(),
    countryPack: ref
        .watch(countryPackCatalogProvider)
        .resolve(pack.id, pack.version, pack.currency.code),
  );
});

/// Persisted catalog streams update only when the relevant SQLite tables change.
final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => DriftCatalogRepository(
    ref.watch(appDatabaseProvider),
    const UuidV7Generator(),
    access: ref.watch(commercialAccessProvider),
  ),
);

final barcodeLabelRepositoryProvider =
    Provider.family<BarcodeLabelRepository, int>(
      (ref, epoch) => DriftCatalogRepository(
        ref.watch(appDatabaseProvider),
        const UuidV7Generator(),
        currencyEpoch: epoch,
        access: ref.watch(commercialAccessProvider),
      ),
    );

final inventoryHistoryRepositoryProvider = Provider<InventoryHistoryRepository>(
  (ref) => DriftInventoryHistoryRepository(
    ref.watch(appDatabaseProvider),
    access: ref.watch(commercialAccessProvider),
  ),
);

final inventoryStockRepositoryProvider = Provider<InventoryStockRepository>(
  (ref) => DriftInventoryStockRepository(
    ref.watch(appDatabaseProvider),
    access: ref.watch(commercialAccessProvider),
  ),
);

/// One indexed lookup for validating cart quantity increases. No subscription
/// or unbounded catalog cache is necessary.
final catalogStockLookupProvider =
    Provider<Future<CatalogItem?> Function(String)>(
      (ref) => ref.watch(catalogRepositoryProvider).findSellableById,
    );

/// Keep exact barcode lookups separate from debounced text searches.
final catalogBarcodeLookupProvider =
    Provider<Future<CatalogItem?> Function(String)>(
      (ref) => ref.watch(catalogRepositoryProvider).findSellableByBarcode,
    );

/// Family providers key subscriptions by filter and page; old pages are
/// disposed when the user navigates or changes a search query.
final catalogPageProvider = StreamProvider.autoDispose
    .family<CatalogPage, CatalogPageQuery>(
      (ref, query) => ref.watch(catalogRepositoryProvider).watchPage(query),
    );

final catalogItemsProvider = StreamProvider<List<CatalogItem>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchItems(),
);

final catalogCategoriesProvider = StreamProvider<List<ProductCategory>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchCategories(),
);

/// Archive streams are subscribed only while an archive view is visible.
final catalogCategoryCountsProvider =
    StreamProvider.autoDispose<Map<String, int>>(
      (ref) =>
          ref.watch(catalogRepositoryProvider).watchCategoryProductCounts(),
    );

final archivedCatalogItemsProvider =
    StreamProvider.autoDispose<List<CatalogItem>>(
      (ref) => ref.watch(catalogRepositoryProvider).watchArchivedItems(),
    );

final archivedCatalogCategoriesProvider =
    StreamProvider.autoDispose<List<ProductCategory>>(
      (ref) => ref.watch(catalogRepositoryProvider).watchArchivedCategories(),
    );

final catalogCommandsProvider = FutureProvider<CatalogCommands>((ref) async {
  final store = await ref.watch(storeConfigurationProvider.future);
  if (store == null) throw StateError('The store must be configured first');
  final pack = ref.watch(countryPackProvider);
  if (store.currencyCode != pack.currency.code ||
      store.countryPackId != pack.id ||
      store.countryPackVersion != pack.version) {
    throw StateError('Active country pack does not match the saved store');
  }
  final repository = ref.watch(catalogRepositoryProvider);
  return CatalogCommands(
    repository: repository is DriftCatalogRepository
        ? repository.forCurrencyEpoch(store.currencyEpoch)
        : repository,
    clock: const SystemClock(),
    ids: const UuidV7Generator(),
    currency: pack.currency,
    deviceId: store.deviceId,
  );
});

final bulkCatalogRepositoryProvider =
    FutureProvider.autoDispose<BulkCatalogRepository>((ref) async {
      final database = ref.watch(appDatabaseProvider);
      final packs = ref.watch(countryPackCatalogProvider);
      final store = await ref.watch(storeConfigurationProvider.future);
      if (store == null) throw StateError('The store must be configured first');
      final currency = packs
          .resolve(
            store.countryPackId,
            store.countryPackVersion,
            store.currencyCode,
          )
          .currency;
      const ids = UuidV7Generator();
      const clock = SystemClock();
      final catalog = DriftCatalogRepository(
        database,
        ids,
        currencyEpoch: store.currencyEpoch,
        access: ref.watch(commercialAccessProvider),
      );
      final commands = CatalogCommands(
        repository: catalog,
        clock: clock,
        ids: ids,
        currency: currency,
        deviceId: store.deviceId,
      );
      return DriftBulkCatalogRepository(
        database,
        catalog,
        commands,
        currency,
        store.currencyEpoch,
        store.deviceId,
        clock,
        access: ref.watch(commercialAccessProvider),
      );
    });

/// Drafts are stored separately from finalized sales and catalog records.
final draftRepositoryProvider = Provider<DraftRepository>(
  (ref) => DriftDraftRepository(
    ref.watch(appDatabaseProvider),
    currencyEpoch: ref
        .watch(storeConfigurationProvider)
        .requireValue!
        .currencyEpoch,
    access: ref.watch(commercialAccessProvider),
  ),
);

final _driftSalesRepositoryProvider = Provider<DriftSalesRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return DriftSalesRepository(
    database: database,
    pack: ref.watch(countryPackProvider),
    currencyEpoch: ref
        .watch(storeConfigurationProvider)
        .requireValue!
        .currencyEpoch,
    stores: DriftStoreConfigurationRepository(
      database,
      access: ref.watch(commercialAccessProvider),
    ),
    readPromotions: DriftPromotionRepository(
      database,
      access: ref.watch(commercialAccessProvider),
    ).readRules,
    readTaxes: DriftTaxRepository(
      database,
      access: ref.watch(commercialAccessProvider),
    ).readRules,
    clock: const SystemClock(),
    ids: const UuidV7Generator(),
    access: ref.watch(commercialAccessProvider),
  );
});

final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => ref.watch(_driftSalesRepositoryProvider),
);

final checkoutRepositoryProvider = Provider<CheckoutRepository>(
  (ref) => ref.watch(_driftSalesRepositoryProvider),
);

/// Local promotional rules are not fetched by loading the product catalog.
final promotionRepositoryProvider = Provider<PromotionRepository>(
  (ref) => DriftPromotionRepository(
    ref.watch(appDatabaseProvider),
    access: ref.watch(commercialAccessProvider),
  ),
);

final promotionRulesProvider = StreamProvider<List<PromotionRule>>(
  (ref) => ref.watch(promotionRepositoryProvider).watchRules(),
);

final promotionCommandsProvider = FutureProvider<PromotionCommands>((
  ref,
) async {
  final store = await ref.watch(storeConfigurationProvider.future);
  if (store == null) throw StateError('The store must be configured first');
  final pack = ref.watch(countryPackProvider);
  if (store.currencyCode != pack.currency.code) {
    throw StateError(
      'Store currency does not match the configured country pack',
    );
  }
  final repository = ref.watch(promotionRepositoryProvider);
  return PromotionCommands(
    repository: repository is DriftPromotionRepository
        ? repository.forCurrencyEpoch(store.currencyEpoch)
        : repository,
    clock: const SystemClock(),
    ids: const UuidV7Generator(),
    currency: pack.currency,
    deviceId: store.deviceId,
  );
});

/// Tax rules are configuration-only. Neither this provider nor the POS
/// provides an automatic tax-calculation path in this milestone.
final taxRepositoryProvider = Provider<TaxRepository>(
  (ref) => DriftTaxRepository(
    ref.watch(appDatabaseProvider),
    access: ref.watch(commercialAccessProvider),
  ),
);

final taxRulesProvider = StreamProvider.autoDispose<List<TaxRule>>(
  (ref) => ref.watch(taxRepositoryProvider).watchRules(),
);

final taxCommandsProvider = FutureProvider<TaxCommands>((ref) async {
  final store = await ref.watch(storeConfigurationProvider.future);
  if (store == null) throw StateError('The store must be configured first');
  return TaxCommands(
    repository: ref.watch(taxRepositoryProvider),
    clock: const SystemClock(),
    ids: const UuidV7Generator(),
    deviceId: store.deviceId,
  );
});

/// Customer queries are lazy and scoped to the active store.
final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  final store = ref.watch(storeConfigurationProvider).requireValue;
  if (store == null) throw StateError('The store must be configured first');
  return DriftCustomerRepository(
    ref.watch(appDatabaseProvider),
    store.id,
    store.deviceId,
    ref.watch(countryPackProvider).currency,
    const SystemClock(),
    const UuidV7Generator(),
    currencyEpoch: store.currencyEpoch,
    access: ref.watch(commercialAccessProvider),
  );
});

final customerPageProvider = FutureProvider.autoDispose
    .family<CustomerPage, ({String search, int offset, bool archived})>(
      (ref, query) => ref
          .watch(customerRepositoryProvider)
          .page(query.search, query.offset, archived: query.archived),
    );

final customerHistoryProvider = FutureProvider.autoDispose
    .family<List<CustomerAccountEntry>, ({String id, int offset})>(
      (ref, query) =>
          ref.watch(customerRepositoryProvider).history(query.id, query.offset),
    );

final cashRepositoryProvider = Provider<CashRepository>(
  (ref) => DriftCashRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(storeConfigurationProvider).requireValue!,
    ref.watch(countryPackProvider).currency,
    const SystemClock(),
    access: ref.watch(commercialAccessProvider),
  ),
);

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => DriftExpenseRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(storeConfigurationProvider).requireValue!,
    ref.watch(countryPackProvider).currency,
    const SystemClock(),
    const UuidV7Generator(),
    access: ref.watch(commercialAccessProvider),
  ),
);

final saleReturnRepositoryProvider = Provider<SaleReturnRepository>(
  (ref) => DriftSaleReturnRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(salesRepositoryProvider),
    ref.watch(storeConfigurationProvider).requireValue!,
    const SystemClock(),
    const UuidV7Generator(),
    access: ref.watch(commercialAccessProvider),
  ),
);

/// Captured at bootstrap, before the database or any cash session is opened.
final applicationStartedAtProvider = Provider<int>(
  (ref) => DateTime.now().millisecondsSinceEpoch,
);

/// Read once when entering a transactional workspace; invalidated on navigation
/// and after return dialogs. Never subscribe to the product catalog to check cash.
typedef CashAccess = ({
  Currency baseCurrency,
  Currency? openCurrency,
  int? sessionOpenedAt,
  int availableMinor,
  String? pendingReturnSaleId,
  bool pendingCheckout,
});

final cashAccessProvider = FutureProvider.autoDispose<CashAccess>((ref) async {
  final currency = ref.watch(countryPackProvider).currency;
  final cash = ref.watch(cashRepositoryProvider);
  final returns = ref.watch(saleReturnRepositoryProvider);
  final session = await cash.current();
  final pending = await returns.pendingSaleId();
  return (
    baseCurrency: currency,
    openCurrency: session?.currency,
    sessionOpenedAt: session?.openedAt,
    availableMinor: session?.expected.minorUnits ?? 0,
    pendingReturnSaleId: pending,
    pendingCheckout: pending == null && await cash.hasPendingCheckout(),
  );
});

/// Reports are read-only and only requested from the reporting surface.
final businessReportRepositoryProvider = Provider<BusinessReportRepository>((
  ref,
) {
  final store = ref.watch(storeConfigurationProvider).requireValue;
  if (store == null) {
    throw StateError('The store must be configured first');
  }
  return DriftBusinessReportRepository(
    ref.watch(appDatabaseProvider),
    store.id,
    ref.watch(countryPackProvider).currency,
    const SystemClock(),
    access: ref.watch(commercialAccessProvider),
  );
});

final purchaseRepositoryProvider = Provider<PurchaseRepository>(
  (ref) => DriftPurchaseRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(storeConfigurationProvider).requireValue!,
    const SystemClock(),
    access: ref.watch(commercialAccessProvider),
  ),
);
