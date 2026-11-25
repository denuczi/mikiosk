/// A single classification policy is shared by validation, persistence and
/// printing. Never normalize away leading zeroes or manufacture a GTIN.
enum CatalogBarcodeKind {
  ean8('EAN8'),
  upca('UPCA'),
  ean13('EAN13'),
  code128('CODE128');

  const CatalogBarcodeKind(this.storageCode);
  final String storageCode;
}

CatalogBarcodeKind catalogBarcodeKind(String value) {
  if (RegExp(r'^\d+$').hasMatch(value)) {
    return switch (value.length) {
      8 => CatalogBarcodeKind.ean8,
      12 => CatalogBarcodeKind.upca,
      13 => CatalogBarcodeKind.ean13,
      _ => CatalogBarcodeKind.code128,
    };
  }
  return CatalogBarcodeKind.code128;
}

bool isValidCatalogBarcode(String value) {
  if (value.length > 64 ||
      value.isEmpty ||
      !RegExp(r'^[\x20-\x7E]+$').hasMatch(value)) {
    return false;
  }
  if (catalogBarcodeKind(value) == CatalogBarcodeKind.code128) {
    return true;
  }
  var weightedSum = 0;
  for (var index = value.length - 2; index >= 0; index--) {
    final digit = int.parse(value[index]);
    final fromRight = value.length - 2 - index;
    weightedSum += digit * (fromRight.isEven ? 3 : 1);
  }
  return (10 - weightedSum % 10) % 10 == int.parse(value[value.length - 1]);
}
