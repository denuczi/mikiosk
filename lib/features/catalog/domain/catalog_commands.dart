// Keep public named constructor parameters while storing dependencies in
// private fields. Initializing formals would expose private parameter names
// to callers outside this library.
// ignore_for_file: prefer_initializing_formals

import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import 'catalog_models.dart';
import 'catalog_repository.dart';
import 'stock_quantity.dart';

/// Validates commands before reaching the repository. No UI-specific errors
/// or database exceptions are deliberately exposed through this API.
final class CatalogCommands {
  const CatalogCommands({
    required CatalogRepository repository,
    required Clock clock,
    required IdGenerator ids,
    required Currency currency,
    required String deviceId,
  }) : _repository = repository,
       _clock = clock,
       _ids = ids,
       _currency = currency,
       _deviceId = deviceId;

  final CatalogRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  final Currency _currency;
  final String _deviceId;

  Future<void> create(ProductInput input) async {
    final item = _validate(input, id: _ids.next(), rowVersion: 1);
    await _repository.insertItem(
      item,
      deviceId: _deviceId,
      timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
    );
  }

  Future<void> update(CatalogItem existing, ProductInput input) async {
    final item = _validate(
      input,
      id: existing.id,
      rowVersion: existing.rowVersion,
      fallbackUnit: existing.unit,
      fallbackStock: existing.stockSteps,
      fallbackCost: existing.cost,
    );
    await _repository.updateItem(
      item,
      deviceId: _deviceId,
      timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
    );
  }

  Future<void> addCategory(String rawName) async {
    final name = _validateName(rawName);
    await _repository.insertCategory(
      ProductCategory(id: _ids.next(), name: name),
      deviceId: _deviceId,
      timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
    );
  }

  /// Category identity is stable: products keep their category ID after a rename.
  Future<void> renameCategory(ProductCategory existing, String rawName) async {
    final name = _validateName(rawName);
    await _repository.updateCategory(
      ProductCategory(
        id: existing.id,
        name: name,
        rowVersion: existing.rowVersion,
      ),
      deviceId: _deviceId,
      timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
    );
  }

  /// Archive instead of physically deleting: history and stable IDs remain intact.
  Future<void> archiveProduct(CatalogItem existing) => _repository.archiveItem(
    existing,
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
  );

  Future<void> archiveProducts(List<CatalogItem> items) =>
      _repository.archiveItems(
        List.unmodifiable(items),
        deviceId: _deviceId,
        timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
      );

  Future<void> archiveMatching(CatalogPageQuery query, CatalogPage page) =>
      _repository.archiveMatching(
        query,
        expectedCount: page.total,
        expectedRevision: page.revision,
        deviceId: _deviceId,
        timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
      );

  Future<void> restoreProduct(
    CatalogItem existing, {
    bool withoutBarcode = false,
  }) => _repository.restoreItem(
    existing,
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
    withoutBarcode: withoutBarcode,
  );

  Future<int> countProductsInCategory(ProductCategory category) =>
      _repository.countProductsInCategory(category.id);

  /// Explicitly unassigning products is a deliberate bulk-edit operation.
  Future<void> archiveCategory(
    ProductCategory existing, {
    bool unassignProducts = false,
    int? expectedLinkedProducts,
  }) => _repository.archiveCategory(
    existing,
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
    unassignProducts: unassignProducts,
    expectedLinkedProducts: expectedLinkedProducts,
  );

  Future<void> restoreCategory(ProductCategory existing) =>
      _repository.restoreCategory(
        existing,
        deviceId: _deviceId,
        timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
      );

  CatalogItem _validate(
    ProductInput input, {
    required String id,
    required int rowVersion,
    QuantityUnit? fallbackUnit,
    int fallbackStock = 0,
    Money? fallbackCost,
  }) {
    final name = _validateName(input.name);
    final normalizedPrice = input.price.trim().replaceAll(',', '.');
    Money price;
    try {
      price = Money.fromDecimal(normalizedPrice, _currency);
    } on FormatException {
      throw const CatalogException(CatalogErrorCode.invalidPrice);
    } on RangeError {
      throw const CatalogException(CatalogErrorCode.invalidPrice);
    }
    if (price.minorUnits < 0) {
      throw const CatalogException(CatalogErrorCode.invalidPrice);
    }
    final categoryId = input.categoryId?.trim();
    if (categoryId != null && categoryId.isEmpty) {
      throw const CatalogException(CatalogErrorCode.invalidCategory);
    }
    final barcode = input.barcode?.trim();
    if (barcode != null && barcode.isNotEmpty && !_validBarcode(barcode)) {
      throw const CatalogException(CatalogErrorCode.invalidBarcode);
    }
    final unit = input.unit ?? fallbackUnit ?? QuantityUnit.each;
    final Money? cost;
    try {
      final raw = input.cost?.trim();
      cost = raw == null
          ? (unit == fallbackUnit ? fallbackCost : null)
          : raw.isEmpty
          ? null
          : Money.fromDecimal(raw.replaceAll(',', '.'), _currency);
    } on FormatException {
      throw const CatalogException(CatalogErrorCode.invalidCost);
    } on RangeError {
      throw const CatalogException(CatalogErrorCode.invalidCost);
    }
    if (cost != null && (cost.minorUnits < 0 || cost.currency != _currency)) {
      throw const CatalogException(CatalogErrorCode.invalidCost);
    }
    final int stock;
    try {
      stock = input.stock == null
          ? fallbackStock
          : StockQuantity.parse(input.stock!, unit);
    } on FormatException {
      throw const CatalogException(CatalogErrorCode.invalidStock);
    } on RangeError {
      throw const CatalogException(CatalogErrorCode.invalidStock);
    }
    if (!StockQuantity.valid(stock, unit)) {
      throw const CatalogException(CatalogErrorCode.invalidStock);
    }
    return CatalogItem(
      id: id,
      name: name,
      price: price,
      cost: cost,
      categoryId: categoryId,
      barcode: barcode == null || barcode.isEmpty ? null : barcode,
      isActive: input.isActive,
      rowVersion: rowVersion,
      unit: unit,
      stockSteps: stock,
      imagePath: input.imagePath,
    );
  }

  static String _validateName(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty ||
        name.length > 120 ||
        RegExp(r'[\x00-\x1F\x7F]').hasMatch(name)) {
      throw const CatalogException(CatalogErrorCode.invalidName);
    }
    return name;
  }

  /// Numeric EAN-8, UPC-A and EAN-13 use a check digit. Other printable ASCII
  /// values are accepted as Code 128 (the scanner is responsible for decoding).
  static bool _validBarcode(String value) {
    if (value.length > 64 || value.isEmpty) return false;
    if (!RegExp(r'^[\x20-\x7E]+$').hasMatch(value)) return false;
    if (!RegExp(r'^\d+$').hasMatch(value)) return true;
    if (value.length != 8 && value.length != 12 && value.length != 13) {
      return true; // Store-generated and supplier-specific numeric labels.
    }
    var weightedSum = 0;
    for (var index = value.length - 2; index >= 0; index--) {
      final digit = int.parse(value[index]);
      final fromRight = value.length - 2 - index;
      weightedSum += digit * (fromRight.isEven ? 3 : 1);
    }
    final expected = (10 - weightedSum % 10) % 10;
    return expected == int.parse(value[value.length - 1]);
  }
}
