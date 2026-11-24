/// Presentation-only barcode labeling shared by the catalog and the POS.
///
/// The `#` prefix is a visual cue that a value is a product barcode. It is
/// never written to storage and never participates in normalization, matching,
/// validation, scanning or queries. The stored barcode stays an exact string,
/// including any leading zeros.
library;

/// Returns the display label for a stored barcode, or null when there is none.
///
/// An empty barcode renders no label (and no stray `#`). The value is otherwise
/// reproduced verbatim so leading zeros and exact characters are preserved.
String? barcodeLabel(String? barcode) {
  if (barcode == null || barcode.isEmpty) return null;
  return '#$barcode';
}
