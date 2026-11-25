import 'package:drift/drift.dart';

/// Legacy stores remain usable until their first explicit cash opening.
Future<bool> cashSessionRequired(GeneratedDatabase db, String storeId) async =>
    (await db
        .customSelect(
          '''
SELECT 1 FROM cash_sessions WHERE store_id=?
 AND NOT EXISTS (SELECT 1 FROM cash_sessions WHERE store_id=? AND closed_at IS NULL)
 LIMIT 1
''',
          variables: [
            Variable.withString(storeId),
            Variable.withString(storeId),
          ],
        )
        .getSingleOrNull()) !=
    null;

/// Conservative bound for all accumulated gross receipts and deposits.
/// Check before accepting money, not only when finalizing a durable checkout.
Future<bool> cashSessionHasCapacity(
  GeneratedDatabase db,
  String storeId,
  int amount,
) async {
  final row = await db
      .customSelect(
        'SELECT s.opening_minor,t.cash_sales,t.noncash_sales,t.credit_sales,t.deposits FROM cash_sessions s JOIN cash_session_totals t ON t.id=s.id WHERE s.store_id=? AND s.closed_at IS NULL',
        variables: [Variable.withString(storeId)],
      )
      .getSingleOrNull();
  if (row == null) return true;
  var total = BigInt.from(amount);
  for (final column in [
    'opening_minor',
    'cash_sales',
    'noncash_sales',
    'credit_sales',
    'deposits',
  ]) {
    total += BigInt.from(row.read<int>(column));
  }
  return total <= (BigInt.one << 63) - BigInt.one;
}
