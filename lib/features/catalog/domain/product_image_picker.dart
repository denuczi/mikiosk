/// Selects one local image file for a product.
///
/// The returned value is the source path chosen by the user, or null when the
/// selection was cancelled. Callers must import the file into managed storage
/// before persisting it; a source path is never a valid product reference.
abstract interface class ProductImagePicker {
  Future<String?> pickImagePath();
}
