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

  String get normalizedPrefix => idPrefix.trim().toLowerCase();

  // Stored sale IDs are canonical lowercase UUIDs. Restrict prefix characters
  // so a pasted SQL LIKE wildcard cannot broaden the result set.
  bool get hasValidPrefix =>
      RegExp(r'^[0-9a-f-]{0,36}$').hasMatch(normalizedPrefix);

  bool get isFiltered =>
      normalizedPrefix.isNotEmpty || fromUtcMs != null || untilUtcMs != null;
}

/// Calendar periods are interpreted in the device's local time zone, matching
/// the date rendered in the ledger. Construct calendar days rather than adding
/// 24-hour durations, which can misclassify sales across DST transitions.
enum SaleHistoryPeriod {
  all,
  today,
  thisWeek,
  lastWeek,
  thisMonth,
  lastMonth,
  custom,
}

typedef SaleHistoryBounds = ({int? fromUtcMs, int? untilUtcMs});

SaleHistoryBounds historyDateBounds(
  SaleHistoryPeriod period,
  DateTime now, {
  DateTime? start,
  DateTime? end,
}) {
  if (period == SaleHistoryPeriod.custom && (start == null || end == null)) {
    throw ArgumentError('Custom history requires both dates');
  }
  final local = now.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final monday = DateTime(day.year, day.month, day.day - day.weekday + 1);
  final (DateTime? from, DateTime? until) = switch (period) {
    SaleHistoryPeriod.all => (null, null),
    SaleHistoryPeriod.today => (
      day,
      DateTime(day.year, day.month, day.day + 1),
    ),
    SaleHistoryPeriod.thisWeek => (
      monday,
      DateTime(monday.year, monday.month, monday.day + 7),
    ),
    SaleHistoryPeriod.lastWeek => (
      DateTime(monday.year, monday.month, monday.day - 7),
      monday,
    ),
    SaleHistoryPeriod.thisMonth => (
      DateTime(day.year, day.month),
      DateTime(day.year, day.month + 1),
    ),
    SaleHistoryPeriod.lastMonth => (
      DateTime(day.year, day.month - 1),
      DateTime(day.year, day.month),
    ),
    SaleHistoryPeriod.custom => (
      DateTime(start!.year, start.month, start.day),
      DateTime(end!.year, end.month, end.day + 1),
    ),
  };
  if (from != null && until != null && !from.isBefore(until)) {
    throw ArgumentError('Invalid sales history date range');
  }
  return (
    fromUtcMs: from?.millisecondsSinceEpoch,
    untilUtcMs: until?.millisecondsSinceEpoch,
  );
}
