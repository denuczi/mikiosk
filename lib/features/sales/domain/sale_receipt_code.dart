/// A receipt identifier is deliberately namespaced, not a product GTIN.
abstract final class SaleReceiptCode {
  static const prefix = 'MIKIOSK:SALE:';
  static final _id = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  static String? encode(String id) => _id.hasMatch(id) ? '$prefix$id' : null;

  static String? decode(String input) {
    final value = input.trim();
    if (!value.toUpperCase().startsWith(prefix)) return null;
    final id = value.substring(prefix.length).toLowerCase();
    return _id.hasMatch(id) ? id : null;
  }
}
