import 'package:drift/drift.dart';

/// v21: classification snapshots and safe removal of unused categories.
/// Legacy records remain unclassified; no accounting meaning is invented.
Future<void> createExpenseReportingSchema(GeneratedDatabase db) async {
  const kinds = "('unclassified','operating','inventory','investment','other')";
  for (final table in ['expense_categories', 'expense_records']) {
    await db.customStatement(
      "ALTER TABLE $table ADD COLUMN nature TEXT NOT NULL DEFAULT 'unclassified' CHECK(nature IN $kinds)",
    );
  }
  await db.customStatement('DROP TRIGGER expense_category_no_delete');
  await db.customStatement('DROP TRIGGER expense_category_update_guard');
  await db.customStatement('''
CREATE TRIGGER expense_category_no_delete BEFORE DELETE ON expense_categories
WHEN EXISTS (SELECT 1 FROM expense_records WHERE category_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'Expense category is in use'); END
''');
  await db.customStatement('''
CREATE TRIGGER expense_category_update_guard BEFORE UPDATE ON expense_categories
WHEN NEW.id IS NOT OLD.id OR NEW.store_id IS NOT OLD.store_id
 OR EXISTS(SELECT 1 FROM expense_categories c WHERE c.store_id=NEW.store_id AND c.name_key=NEW.name_key AND c.id!=OLD.id)
 OR ((NEW.name IS NOT OLD.name OR NEW.name_key IS NOT OLD.name_key)
 AND EXISTS (SELECT 1 FROM expense_records WHERE category_id=OLD.id))
BEGIN SELECT RAISE(ABORT,'Expense category history is immutable'); END
''');
  await db.customStatement('''
CREATE TRIGGER expense_nature_guard BEFORE INSERT ON expense_records
WHEN (NEW.reversal_of IS NULL AND NOT EXISTS (
 SELECT 1 FROM expense_categories c WHERE c.id=NEW.category_id AND c.nature=NEW.nature))
 OR (NEW.reversal_of IS NOT NULL AND NOT EXISTS (
 SELECT 1 FROM expense_records e WHERE e.id=NEW.reversal_of AND e.nature=NEW.nature))
BEGIN SELECT RAISE(ABORT,'Invalid expense classification snapshot'); END
''');
  await db.customStatement(
    'CREATE INDEX expense_category_usage ON expense_records(category_id)',
  );
}
