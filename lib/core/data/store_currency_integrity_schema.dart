import 'package:drift/drift.dart';

import '../domain/currency_profiles.dart';

/// v18: separate commercial mutation token from the monetary epoch. The
/// epoch is the last immutable conversion ID; renaming a store does not alter it.
Future<void> createStoreCurrencyIntegritySchema(GeneratedDatabase db) async {
  await db.customStatement('''
CREATE TABLE currency_plan_revision (
 slot INTEGER PRIMARY KEY CHECK(slot=1),
 revision INTEGER NOT NULL CHECK(typeof(revision)='integer' AND revision>=0)
)
''');
  await db.customStatement('INSERT INTO currency_plan_revision VALUES (1,0)');
  for (final table in [
    'store_profiles',
    'catalog_products',
    'discount_rules',
    'customer_records',
    'saved_draft_records',
    'checkout_attempt_records',
  ]) {
    for (final operation in ['INSERT', 'UPDATE', 'DELETE']) {
      await db.customStatement('''
CREATE TRIGGER currency_revision_${table}_${operation.toLowerCase()}
AFTER $operation ON $table
BEGIN UPDATE currency_plan_revision SET revision=revision+1 WHERE slot=1; END
''');
    }
  }
  await db.customStatement('''
CREATE TABLE currency_change_details (
 change_id INTEGER PRIMARY KEY REFERENCES store_currency_changes(id) ON DELETE RESTRICT,
 method TEXT NOT NULL CHECK(method IN ('manual','nominal')),
 zero_amounts INTEGER NOT NULL CHECK(zero_amounts>=0)
)
''');
  await db.customStatement('''
CREATE TABLE currency_promotion_changes (
 change_id INTEGER NOT NULL REFERENCES currency_change_details(change_id) ON DELETE RESTRICT,
 promotion_id TEXT NOT NULL REFERENCES discount_rules(id) ON DELETE RESTRICT,
 kind TEXT NOT NULL CHECK(kind IN ('fixed','percentage')),
 before_value INTEGER NOT NULL, after_value INTEGER NOT NULL,
 before_minimum INTEGER NOT NULL, after_minimum INTEGER NOT NULL,
 PRIMARY KEY(change_id,promotion_id)
)
''');
  for (final table in [
    'currency_change_details',
    'currency_promotion_changes',
  ]) {
    for (final operation in ['UPDATE', 'DELETE']) {
      await db.customStatement('''
CREATE TRIGGER currency_integrity_${table}_${operation.toLowerCase()}
BEFORE $operation ON $table
BEGIN SELECT RAISE(ABORT, 'Currency audit is immutable'); END
''');
    }
  }
  // Deleted promotions are historical records, not convertible configuration.
  await db.customStatement('''
CREATE TRIGGER currency_integrity_deleted_promotion BEFORE UPDATE ON discount_rules
WHEN OLD.deleted_at IS NOT NULL AND (
 NEW.currency_code IS NOT OLD.currency_code OR
 NEW.currency_fraction_digits IS NOT OLD.currency_fraction_digits OR
 NEW.value IS NOT OLD.value OR NEW.minimum_subtotal_minor IS NOT OLD.minimum_subtotal_minor OR
 NEW.kind IS NOT OLD.kind OR NEW.deleted_at IS NOT OLD.deleted_at
)
BEGIN SELECT RAISE(ABORT, 'Deleted promotion is historical'); END
''');
  // Do not let a future profile editor change currency without a recorded
  // transition. The conversion inserts its audit/detail first, in one transaction.
  await db.customStatement('''
CREATE TRIGGER currency_integrity_profile_transition
BEFORE UPDATE OF currency_code,country_pack_id,country_pack_version ON store_profiles
WHEN (NEW.currency_code IS NOT OLD.currency_code OR
 NEW.country_pack_id IS NOT OLD.country_pack_id OR
 NEW.country_pack_version IS NOT OLD.country_pack_version) AND NOT EXISTS (
 SELECT 1 FROM store_currency_changes a JOIN currency_change_details d ON d.change_id=a.id
 WHERE a.store_id=OLD.id AND a.id=(SELECT MAX(id) FROM store_currency_changes WHERE store_id=OLD.id)
 AND a.source_code=OLD.currency_code AND a.target_code=NEW.currency_code
 AND a.source_code!=a.target_code
 AND NEW.country_pack_version=1 AND NEW.country_pack_id=CASE
 WHEN NEW.currency_code='USD' THEN 'generic' ELSE 'currency-'||lower(NEW.currency_code) END
)
BEGIN SELECT RAISE(ABORT, 'Currency change requires audited transition'); END
''');
  // v17 audits lack details: do not fabricate a conversion method or values.
  // Validate writes even before the first conversion when a store exists.
  // Use the same precision metadata as the supported v1 country-pack catalog.
  final precision = [
    legacyCurrencyProfile,
    ...supportedCurrencyProfiles,
  ].map((p) => "WHEN '${p.$1}' THEN ${p.$2}").join(' ');
  for (final (table, code, digits) in [
    ('catalog_products', 'NEW.currency_code', 'NEW.currency_fraction_digits'),
    ('discount_rules', 'NEW.currency_code', 'NEW.currency_fraction_digits'),
    ('customer_records', 'NEW.currency_code', 'NEW.fraction_digits'),
    (
      'saved_draft_records',
      "json_extract(NEW.payload, '\$.currency')",
      "json_extract(NEW.payload, '\$.fractionDigits')",
    ),
    ('sale_records', 'NEW.currency_code', 'NEW.currency_fraction_digits'),
  ]) {
    for (final operation
        in (table == 'sale_records' ? ['INSERT'] : ['INSERT', 'UPDATE'])) {
      final trigger = 'currency_guard_${table}_${operation.toLowerCase()}';
      await db.customStatement('DROP TRIGGER IF EXISTS $trigger');
      final live = table == 'discount_rules' && operation == 'UPDATE'
          ? 'AND (OLD.deleted_at IS NULL OR NEW.deleted_at IS NULL)'
          : '';
      await db.customStatement('''
CREATE TRIGGER $trigger BEFORE $operation ON $table
WHEN EXISTS (SELECT 1 FROM store_profiles WHERE slot='primary' AND deleted_at IS NULL)
 $live AND NOT EXISTS (
 SELECT 1 FROM store_profiles s WHERE s.slot='primary' AND s.deleted_at IS NULL
 AND s.currency_code=$code AND $digits=CASE s.currency_code $precision ELSE NULL END
)
BEGIN SELECT RAISE(ABORT, 'Obsolete commercial currency'); END
''');
    }
  }
}
