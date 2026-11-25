import 'package:drift/drift.dart';

/// Stable across ordinary store edits; changes even on A → B → A conversion.
Future<int> readCurrencyEpoch(GeneratedDatabase db) async =>
    (await db
            .customSelect(
              'SELECT COALESCE(MAX(id),0) AS epoch FROM store_currency_changes',
            )
            .getSingle())
        .read<int>('epoch');

/// Call inside the same transaction as a commercial mutation. A repository
/// constructed without an epoch is bound to generation zero, not exempted.
Future<void> requireCurrencyEpoch(GeneratedDatabase db, int expected) async {
  if (await readCurrencyEpoch(db) != expected) {
    throw StateError('Obsolete monetary session');
  }
}
