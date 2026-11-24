import 'package:sqlite3/sqlite3.dart';

/// Remove the v11 additions from a current fixture before simulating an older
/// version. Production migrations never drop these columns or triggers.
void removeV11CustomerCredit(Database db) {
  for (final trigger in [
    'customer_revision_insert',
    'customer_revision_update',
    'customer_revision_delete',
    'customer_archive_guard',
    'customer_checkout_lock',
    'customer_no_delete',
    'sale_records_customer_bounds',
    'checkout_attempt_records_customer_bounds',
  ]) {
    db.execute('DROP TRIGGER $trigger');
  }
  db.execute('DROP INDEX idx_customer_active_name');
  db.execute('DROP INDEX idx_customer_sale_debt');
  db.execute('DROP INDEX IF EXISTS idx_sales_customer_history');
  db.execute('DROP TABLE customer_selection_revision');
  for (final table in ['sale_records', 'checkout_attempt_records']) {
    for (final column in ['customer_id', 'customer_name', 'credit_minor']) {
      db.execute('ALTER TABLE $table DROP COLUMN $column');
    }
  }
  db.execute('ALTER TABLE customer_records DROP COLUMN archived_at');
  db.execute('ALTER TABLE customer_account_entries DROP COLUMN sale_id');
}
