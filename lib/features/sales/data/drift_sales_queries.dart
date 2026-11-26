part of 'drift_sales_repository.dart';

/// Operational history and details share the same transaction and projection.
mixin _SalesQueries on _SalesReadContext {
  @override
  Future<RecordedSale?> find(String storeId, String saleId) =>
      _db.transaction(() async {
        _access.require(AccessAction.readOperationalSales);
        final row =
            await (_db.select(_db.saleRecords)..where(
                  (row) => row.storeId.equals(storeId) & row.id.equals(saleId),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        final sale = await _details(row);
        _access.require(AccessAction.readOperationalSales);
        return _visibleSale(sale);
      });

  @override
  Future<RecordedSale?> findByDraft(String storeId, String draftId) =>
      _db.transaction(() async {
        _access.require(AccessAction.readOperationalSales);
        final row =
            await (_db.select(_db.saleRecords)..where(
                  (row) =>
                      row.storeId.equals(storeId) & row.draftId.equals(draftId),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        final sale = await _details(row);
        _access.require(AccessAction.readOperationalSales);
        return _visibleSale(sale);
      });

  Future<RecordedSale> _details(SaleRecord row) async {
    final header = SaleRecordMapper.readHeader(row);
    final lines =
        await (_db.select(_db.saleLineRecords)
              ..where((line) => line.saleId.equals(row.id))
              ..orderBy([(line) => OrderingTerm.asc(line.position)]))
            .get();
    final payments =
        await (_db.select(_db.salePaymentRecords)
              ..where((payment) => payment.saleId.equals(row.id))
              ..orderBy([(payment) => OrderingTerm.asc(payment.position)]))
            .get();
    final audit = await _db
        .customSelect(
          "SELECT operator_name FROM commercial_audit_events WHERE event_kind='sale_completed' AND resource_id=?",
          variables: [Variable.withString(row.id)],
        )
        .getSingleOrNull();
    return RecordedSale(
      recordedBy: audit?.read<String>('operator_name'),
      id: row.id,
      finalizedAtUtcMs: row.finalizedAt,
      customer: row.customerId == null
          ? null
          : (
              id: row.customerId!,
              name: row.customerName!,
              credit: Money(row.creditMinor!, header.currency),
            ),
      quote: SaleQuote(
        header: header,
        lines: lines.map(
          (line) => SaleRecordMapper.readLine(line, header.currency),
        ),
      ),
      payments: payments.map(
        (payment) => SaleRecordMapper.readPayment(payment, header.currency),
      ),
    );
  }

  @override
  Future<List<SaleHistoryEntry>> history(
    String storeId, {
    String? customerId,
    SaleHistoryFilter filter = const SaleHistoryFilter(),
    SaleHistoryCursor? before,
    int limit = 50,
  }) => _db.transaction(() async {
    _access.require(AccessAction.readOperationalSales);
    if (limit < 1 || limit > 100) {
      throw const CheckoutException(CheckoutFailure.invalidPage);
    }
    final from = filter.fromUtcMs;
    final until = filter.untilUtcMs;
    if (from != null && until != null && from >= until) {
      throw const CheckoutException(CheckoutFailure.invalidPage);
    }
    if (!filter.hasValidPrefix) return const [];
    final prefix = filter.normalizedPrefix;
    final query = _db.select(_db.saleRecords)
      ..where((row) {
        var scope = customerId == null
            ? row.storeId.equals(storeId)
            : row.storeId.equals(storeId) & row.customerId.equals(customerId);
        if (prefix.isNotEmpty) {
          scope =
              scope &
              (prefix.length == 36
                  ? row.id.equals(prefix)
                  : row.id.like('$prefix%'));
        }
        if (from != null) {
          scope = scope & row.finalizedAt.isBiggerOrEqualValue(from);
        }
        if (until != null) {
          scope = scope & row.finalizedAt.isSmallerThanValue(until);
        }
        if (before == null) return scope;
        return scope &
            (row.finalizedAt.isSmallerThanValue(before.finalizedAtUtcMs) |
                (row.finalizedAt.equals(before.finalizedAtUtcMs) &
                    row.id.isSmallerThanValue(before.id)));
      })
      ..orderBy([
        (row) => OrderingTerm.desc(row.finalizedAt),
        (row) => OrderingTerm.desc(row.id),
      ])
      ..limit(limit);
    final rows = await query.get();
    final returns = <String, QueryRow>{};
    if (rows.isNotEmpty) {
      final marks = List.filled(rows.length, '?').join(',');
      final summaries = await _db
          .customSelect(
            '''
SELECT r.sale_id, SUM(r.total_minor) AS refunded, MAX(r.kind='cancellation') AS cancelled,
 NOT EXISTS (SELECT 1 FROM sale_line_records o WHERE o.sale_id=r.sale_id AND o.quantity>(SELECT COALESCE(SUM(l.quantity),0) FROM sale_return_lines l WHERE l.sale_id=o.sale_id AND l.position=o.position)) AS complete
FROM sale_returns r WHERE r.sale_id IN ($marks) GROUP BY r.sale_id
''',
            variables: [for (final row in rows) Variable.withString(row.id)],
          )
          .get();
      for (final summary in summaries) {
        returns[summary.read<String>('sale_id')] = summary;
      }
    }
    _access.require(AccessAction.readOperationalSales);
    return List<SaleHistoryEntry>.unmodifiable([
      for (final row in rows)
        (
          id: row.id,
          storeId: row.storeId,
          finalizedAtUtcMs: row.finalizedAt,
          total: Money(row.totalMinor, SaleRecordMapper.currency(row)),
          customerName: row.customerName,
          credit: Money(row.creditMinor ?? 0, SaleRecordMapper.currency(row)),
          refunded: Money(
            returns[row.id]?.read<int>('refunded') ?? 0,
            SaleRecordMapper.currency(row),
          ),
          hasReturns: returns.containsKey(row.id),
          fullyReturned: returns[row.id]?.read<int>('complete') == 1,
          cancelled: returns[row.id]?.read<int>('cancelled') == 1,
        ),
    ]);
  });
}
