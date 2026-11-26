import 'package:drift/drift.dart';

/// Additive v27 indexes. Share the same definitions between migrations and
/// staged backup upgrades. Do not change the existing history indexes.
const reportPerformanceIndexes = <String, String>{
  'idx_report_sale_scope': 'sale_records(store_id,currency_code,currency_fraction_digits,finalized_at,id)',
  'idx_report_return_date': 'sale_returns(recorded_at,sale_id,id)',
  'idx_report_cash_movement_date': 'cash_movements(session_id,recorded_at)',
  'idx_report_debt_scope':
      'customer_records(store_id,currency_code,fraction_digits,balance_minor)',
};

Iterable<String> get reportPerformanceStatements => [
  for (final index in reportPerformanceIndexes.entries)
    'CREATE INDEX IF NOT EXISTS ${index.key} ON ${index.value}',
];

Future<void> createReportPerformanceSchema(GeneratedDatabase db) async {
  for (final statement in reportPerformanceStatements) {
    await db.customStatement(statement);
  }
}
