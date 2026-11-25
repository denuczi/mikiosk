import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';

void main() {
  final now = DateTime(2026, 11, 24, 14, 30);

  test('calendar periods use local midnight and exclusive end', () {
    void expectBounds(HistoryPeriod period, DateTime start, DateTime end) {
      final bounds = historyDateBounds(period, now);
      expect(bounds.fromUtcMs, start.millisecondsSinceEpoch);
      expect(bounds.untilUtcMs, end.millisecondsSinceEpoch);
    }

    expectBounds(
      HistoryPeriod.today,
      DateTime(2026, 11, 24),
      DateTime(2026, 11, 25),
    );
    expectBounds(
      HistoryPeriod.thisWeek,
      DateTime(2026, 11, 23),
      DateTime(2026, 11, 30),
    );
    expectBounds(
      HistoryPeriod.lastWeek,
      DateTime(2026, 11, 16),
      DateTime(2026, 11, 23),
    );
    expectBounds(
      HistoryPeriod.thisMonth,
      DateTime(2026, 11),
      DateTime(2026, 12),
    );
    expectBounds(
      HistoryPeriod.lastMonth,
      DateTime(2026, 10),
      DateTime(2026, 11),
    );
    expect(historyDateBounds(HistoryPeriod.all, now), (
      fromUtcMs: null,
      untilUtcMs: null,
    ));
  });

  test('custom date includes the entire final calendar day', () {
    final bounds = historyDateBounds(
      HistoryPeriod.custom,
      now,
      start: DateTime(2026, 10, 31),
      end: DateTime(2026, 11, 1),
    );
    expect(bounds.fromUtcMs, DateTime(2026, 10, 31).millisecondsSinceEpoch);
    expect(bounds.untilUtcMs, DateTime(2026, 11, 2).millisecondsSinceEpoch);
    expect(
      () => historyDateBounds(HistoryPeriod.custom, now),
      throwsArgumentError,
    );
    expect(
      () => historyDateBounds(
        HistoryPeriod.custom,
        now,
        start: DateTime(2026, 11, 3),
        end: DateTime(2026, 11, 1),
      ),
      throwsArgumentError,
    );
  });

  test('ID search normalizes case and refuses wildcard characters', () {
    const filter = SaleHistoryFilter(idPrefix: ' ABC-123 ');
    expect(filter.normalizedPrefix, 'abc-123');
    expect(filter.hasValidPrefix, isTrue);
    expect(const SaleHistoryFilter(idPrefix: '%').hasValidPrefix, isFalse);
    expect(const SaleHistoryFilter(idPrefix: '_').hasValidPrefix, isFalse);
    expect(const SaleHistoryFilter().isFiltered, isFalse);
  });
}
