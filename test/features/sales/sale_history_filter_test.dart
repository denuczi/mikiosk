import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';

void main() {
  final now = DateTime(2026, 11, 24, 14, 30);

  test('calendar periods use local midnight and exclusive end', () {
    void expectBounds(SaleHistoryPeriod period, DateTime start, DateTime end) {
      final bounds = historyDateBounds(period, now);
      expect(bounds.fromUtcMs, start.millisecondsSinceEpoch);
      expect(bounds.untilUtcMs, end.millisecondsSinceEpoch);
    }

    expectBounds(
      SaleHistoryPeriod.today,
      DateTime(2026, 11, 24),
      DateTime(2026, 11, 25),
    );
    expectBounds(
      SaleHistoryPeriod.thisWeek,
      DateTime(2026, 11, 23),
      DateTime(2026, 11, 30),
    );
    expectBounds(
      SaleHistoryPeriod.lastWeek,
      DateTime(2026, 11, 16),
      DateTime(2026, 11, 23),
    );
    expectBounds(
      SaleHistoryPeriod.thisMonth,
      DateTime(2026, 11),
      DateTime(2026, 12),
    );
    expectBounds(
      SaleHistoryPeriod.lastMonth,
      DateTime(2026, 10),
      DateTime(2026, 11),
    );
    expect(historyDateBounds(SaleHistoryPeriod.all, now), (
      fromUtcMs: null,
      untilUtcMs: null,
    ));
  });

  test('custom date includes the entire final calendar day', () {
    final bounds = historyDateBounds(
      SaleHistoryPeriod.custom,
      now,
      start: DateTime(2026, 10, 31),
      end: DateTime(2026, 11, 1),
    );
    expect(bounds.fromUtcMs, DateTime(2026, 10, 31).millisecondsSinceEpoch);
    expect(bounds.untilUtcMs, DateTime(2026, 11, 2).millisecondsSinceEpoch);
    expect(
      () => historyDateBounds(SaleHistoryPeriod.custom, now),
      throwsArgumentError,
    );
    expect(
      () => historyDateBounds(
        SaleHistoryPeriod.custom,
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
