/// Centralized product-image limits shared by validation, storage and tests.
///
/// The file dialog filter is only a hint; every boundary is enforced again on
/// the actual bytes before a file is accepted.
abstract final class ProductImagePolicy {
  static const String directoryName = 'product-images';
  static const int maxFileBytes = 5 * 1024 * 1024;
  static const int maxPixelCount = 20 * 1000 * 1000;
  static const List<String> acceptedExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
  static const int validationDecodeEdge = 64;
}

enum ProductImageErrorCode {
  unsupportedFormat,
  fileTooLarge,
  imageTooLarge,
  invalidImage,
  unreadableFile,
  storageFailure,
}

final class ProductImageException implements Exception {
  const ProductImageException(this.code, [this.cause]);

  final ProductImageErrorCode code;
  final Object? cause;

  @override
  String toString() => 'ProductImageException($code)';
}
