/// Calendar periods are interpreted in the device's local time zone, matching
/// the date rendered in the ledger. Construct calendar days rather than adding
/// 24-hour durations, which can misclassify sales across DST transitions.
enum HistoryPeriod {
  all,
  today,
  thisWeek,
  lastWeek,
  thisMonth,
  lastMonth,
  custom,
}

typedef HistoryDateBounds = ({int? fromUtcMs, int? untilUtcMs});

HistoryDateBounds historyDateBounds(
  HistoryPeriod period,
  DateTime now, {
  DateTime? start,
  DateTime? end,
}) {
  if (period == HistoryPeriod.custom && (start == null || end == null)) {
    throw ArgumentError('Custom history requires both dates');
  }
  final local = now.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final monday = DateTime(day.year, day.month, day.day - day.weekday + 1);
  final (DateTime? from, DateTime? until) = switch (period) {
    HistoryPeriod.all => (null, null),
    HistoryPeriod.today => (day, DateTime(day.year, day.month, day.day + 1)),
    HistoryPeriod.thisWeek => (
      monday,
      DateTime(monday.year, monday.month, monday.day + 7),
    ),
    HistoryPeriod.lastWeek => (
      DateTime(monday.year, monday.month, monday.day - 7),
      monday,
    ),
    HistoryPeriod.thisMonth => (
      DateTime(day.year, day.month),
      DateTime(day.year, day.month + 1),
    ),
    HistoryPeriod.lastMonth => (
      DateTime(day.year, day.month - 1),
      DateTime(day.year, day.month),
    ),
    HistoryPeriod.custom => (
      DateTime(start!.year, start.month, start.day),
      DateTime(end!.year, end.month, end.day + 1),
    ),
  };
  if (from != null && until != null && !from.isBefore(until)) {
    throw ArgumentError('Invalid history date range');
  }
  return (
    fromUtcMs: from?.millisecondsSinceEpoch,
    untilUtcMs: until?.millisecondsSinceEpoch,
  );
}
