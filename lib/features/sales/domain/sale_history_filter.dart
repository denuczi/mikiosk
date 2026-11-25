import 'sale_receipt_code.dart';

export '../../../core/domain/history_date_range.dart';

/// Shared query criteria for history and future report exports. Date bounds
/// are UTC milliseconds, inclusive at the start and exclusive at the end.
final class SaleHistoryFilter {
  const SaleHistoryFilter({
    this.idPrefix = '',
    this.fromUtcMs,
    this.untilUtcMs,
  });

  final String idPrefix;
  final int? fromUtcMs;
  final int? untilUtcMs;

  String get normalizedPrefix =>
      SaleReceiptCode.decode(idPrefix) ?? idPrefix.trim().toLowerCase();

  // Stored sale IDs are canonical lowercase UUIDs. Restrict prefix characters
  // so a pasted SQL LIKE wildcard cannot broaden the result set.
  bool get hasValidPrefix =>
      RegExp(r'^[0-9a-f-]{0,36}$').hasMatch(normalizedPrefix);

  bool get isFiltered =>
      normalizedPrefix.isNotEmpty || fromUtcMs != null || untilUtcMs != null;
}
