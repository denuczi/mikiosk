import '../../features/access/domain/access_policy.dart';
import '../../features/access/domain/commercial_access.dart';
import '../../core/data/app_database.dart';
import '../../core/domain/money.dart';
import '../../core/domain/quantity.dart';
import '../../core/presentation/money_display.dart';
import '../../core/presentation/quantity_unit_label.dart';
import '../../features/catalog/domain/barcode_labels.dart';
import '../../features/catalog/domain/catalog_models.dart';
import '../../features/promotions/domain/promotion_rule.dart';
import '../../features/sales/domain/draft_cart.dart';
import '../../features/settings/domain/store_profile.dart';
import '../../features/taxes/data/drift_tax_repository.dart';
import '../../features/taxes/domain/tax_preview.dart';
import '../../features/taxes/domain/tax_rule.dart';
import '../../l10n/generated/app_localizations.dart';
import 'barcode_labels_pdf.dart';

enum BarcodeLabelSourceFailure { missingCode, pricing }

final class BarcodeLabelSourceException implements Exception {
  const BarcodeLabelSourceException(this.failure, this.productName);
  final BarcodeLabelSourceFailure failure;
  final String productName;
}

/// Use the same integer pricing/tax engine as the POS for one full selling
/// unit. No manual discounts, coupons or automatic promotions are applied.
Money regularLabelPrice(CatalogItem item, List<TaxRule> rules) {
  final cart = DraftCart(currency: item.price.currency).add(item);
  return TaxPreviewEngine.quote(
    cart,
    PromotionQuote(discount: Money(0, cart.currency), total: cart.total),
    rules,
  ).total;
}

/// Read the current catalog, price rules and store name from one snapshot.
/// This never creates a draft, stock reservation or sale.
Future<List<BarcodeLabelEntry>> loadBarcodeLabelEntries({
  required AppDatabase database,
  required CommercialAccess access,
  required BarcodeLabelRepository repository,
  required StoreProfileRepository profiles,
  required Map<String, int> selection,
  required AppLocalizations l10n,
  required MoneyDisplay display,
  required bool showStore,
  required bool showName,
  required bool showPrice,
  required bool showUnit,
}) => database.transaction(() async {
  access.require(AccessAction.manageCatalog);
  final items = await repository.loadLabelProducts(selection.keys.toList());
  final rules = showPrice
      ? await DriftTaxRepository(database, access: access).readRules()
      : const <TaxRule>[];
  final store = showStore
      ? (await profiles.load()).details[StoreProfileField.businessName]
      : null;
  return [
    for (final item in items)
      BarcodeLabelEntry(
        productName: item.name,
        code:
            item.barcode ??
            (throw BarcodeLabelSourceException(
              BarcodeLabelSourceFailure.missingCode,
              item.name,
            )),
        copies: selection[item.id]!,
        store: store,
        name: showName ? item.name : null,
        price: showPrice ? _price(item, rules, display, l10n, showUnit) : null,
        unit: showUnit && !showPrice
            ? quantityUnitLabel(item.unit, l10n)
            : null,
      ),
  ];
});

String _price(
  CatalogItem item,
  List<TaxRule> rules,
  MoneyDisplay display,
  AppLocalizations l10n,
  bool showUnit,
) {
  try {
    final price = display.formatWithCode(regularLabelPrice(item, rules));
    if (item.unit == QuantityUnit.each) {
      return showUnit ? '$price / ${l10n.unitEach}' : price;
    }
    return '$price / ${item.unit.symbol}';
  } on Exception {
    throw BarcodeLabelSourceException(
      BarcodeLabelSourceFailure.pricing,
      item.name,
    );
  } on ArgumentError {
    throw BarcodeLabelSourceException(
      BarcodeLabelSourceFailure.pricing,
      item.name,
    );
  } on StateError {
    throw BarcodeLabelSourceException(
      BarcodeLabelSourceFailure.pricing,
      item.name,
    );
  }
}
