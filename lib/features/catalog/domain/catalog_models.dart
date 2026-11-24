import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';

/// A sellable product from the local catalog. Price is expressed in minor units.
/// Cart and completed sales must retain their own price snapshots.
final class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.price,
    required this.categoryId,
    required this.barcode,
    required this.isActive,
    required this.rowVersion,
    this.unit = QuantityUnit.each,
    this.imagePath,
    this.cost,
    this.stockSteps = 0,
    this.reservedSteps = 0,
  });

  final String id;
  final String name;
  final Money price;

  /// Acquisition cost per selling unit, excluding recoverable input taxes.
  final Money? cost;
  final String? categoryId;
  final String? barcode;
  final bool isActive;
  final int rowVersion;
  final QuantityUnit unit;
  final int stockSteps;
  final int reservedSteps;

  int get availableSteps => stockSteps - reservedSteps;
  bool get canSell => isActive && availableSteps > 0;

  /// Portable, application-managed relative reference to the primary image
  /// (e.g. `product-images/<id>.jpg`). Null when the product has no image.
  /// The original source file is never stored here.
  final String? imagePath;
}

final class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    this.rowVersion = 1,
  });

  final String id;
  final String name;
  final int rowVersion;
}

/// User-provided values are parsed and validated before reaching SQLite.
final class ProductInput {
  const ProductInput({
    required this.name,
    required this.price,
    this.categoryId,
    this.barcode,
    this.isActive = true,
    this.unit,
    this.imagePath,
    this.stock,
    this.cost,
  });

  final String name;
  final String price;
  final String? categoryId;
  final String? barcode;
  final bool isActive;

  /// Null preserves the existing selling unit on an update; creates use pieces.
  final QuantityUnit? unit;

  /// Desired primary-image reference after the save. Null removes any image.
  /// The caller imports the file into managed storage before submitting.
  final String? imagePath;
  final String? stock;

  /// Null preserves the same-unit cost; an empty string explicitly clears it.
  final String? cost;
}

enum CatalogErrorCode {
  invalidName,
  invalidPrice,
  invalidCost,
  invalidBarcode,
  duplicateBarcode,
  staleRecord,
  invalidCategory,
  categoryHasProducts,
  invalidStock,
  stockUnitChange,
  stockReserved,
}

final class CatalogException implements Exception {
  const CatalogException(this.code);

  final CatalogErrorCode code;
}

/// A bounded query for the catalog. Offset pages are deterministic thanks to
/// sorting by case-insensitive name and then immutable product ID.
enum CatalogPageScope { sellable, live, active, inactive, outOfStock, archived }

final class CatalogPageQuery {
  const CatalogPageQuery({
    required this.scope,
    this.search = '',
    this.categoryId,
    this.offset = 0,
    this.limit = 60,
  });

  final CatalogPageScope scope;
  final String search;
  final String? categoryId;
  final int offset;
  final int limit;

  @override
  bool operator ==(Object other) =>
      other is CatalogPageQuery &&
      scope == other.scope &&
      search == other.search &&
      categoryId == other.categoryId &&
      offset == other.offset &&
      limit == other.limit;

  @override
  int get hashCode => Object.hash(scope, search, categoryId, offset, limit);
}

final class CatalogPage {
  const CatalogPage({
    required this.items,
    required this.total,
    this.revision = 0,
  });

  final List<CatalogItem> items;
  final int total;
  final int revision;
}
