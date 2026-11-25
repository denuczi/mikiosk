import 'package:drift/drift.dart';

/// Expand the ledger's unit CHECK without changing historical IDs, quantities,
/// references or immutability guards. Called inside the upgrade transaction.
Future<void> expandInventoryUnits(GeneratedDatabase db) async {
  final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
  if (fk.read<int>('foreign_keys') != 0) {
    throw StateError(
      'Inventory migration requires foreign keys disabled before the transaction',
    );
  }
  final table = await db
      .customSelect(
        "SELECT sql FROM sqlite_schema WHERE type = 'table' AND name = 'inventory_movements'",
      )
      .getSingle();
  final sql = table.read<String>('sql');
  const oldUnits = "'each', 'kilogram', 'liter'";
  const newUnits =
      "'each', 'kilogram', 'liter', 'gram', 'pound', 'ounce', 'milliliter', 'us_gallon', 'meter', 'centimeter'";
  const prefix = 'CREATE TABLE inventory_movements (';
  if (!sql.startsWith(prefix) ||
      !sql.contains(oldUnits) ||
      sql.contains(newUnits)) {
    throw StateError('Unexpected v22 inventory ledger schema');
  }
  final objects = await db.customSelect("""
SELECT type, name, sql FROM sqlite_schema
WHERE sql IS NOT NULL AND (
 (type = 'index' AND tbl_name = 'inventory_movements') OR
 (type = 'trigger' AND (tbl_name = 'inventory_movements' OR instr(lower(sql), 'inventory_movements') > 0))
)
ORDER BY type, name
""").get();
  final sequence = await db
      .customSelect(
        "SELECT seq FROM sqlite_sequence WHERE name = 'inventory_movements'",
      )
      .getSingleOrNull();
  final before = await db
      .customSelect('SELECT COUNT(*) AS n FROM inventory_movements')
      .getSingle();
  String quoteIdentifier(String name) => '"${name.replaceAll('"', '""')}"';
  for (final object in objects) {
    if (object.read<String>('type') == 'trigger') {
      await db.customStatement(
        'DROP TRIGGER ${quoteIdentifier(object.read<String>('name'))}',
      );
    }
  }
  await db.customStatement(
    sql
        .replaceFirst(prefix, 'CREATE TABLE inventory_movements_v23 (')
        .replaceFirst(oldUnits, newUnits),
  );
  const columns =
      'id, product_id, product_name, unit_code, previous_steps, resulting_steps, kind, recorded_at, device_id, product_version, sale_id';
  await db.customStatement(
    'INSERT INTO inventory_movements_v23 ($columns) SELECT $columns FROM inventory_movements',
  );
  final after = await db
      .customSelect('SELECT COUNT(*) AS n FROM inventory_movements_v23')
      .getSingle();
  if (before.read<int>('n') != after.read<int>('n')) {
    throw StateError('Inventory migration row count mismatch');
  }
  await db.customStatement('DROP TABLE inventory_movements');
  await db.customStatement(
    'ALTER TABLE inventory_movements_v23 RENAME TO inventory_movements',
  );
  if (sequence != null) {
    await db.customStatement(
      "UPDATE sqlite_sequence SET seq = max(seq, ?) WHERE name = 'inventory_movements'",
      [sequence.read<int>('seq')],
    );
  }
  for (final object in objects) {
    await db.customStatement(object.read<String>('sql'));
  }
  final violations = await db.customSelect('PRAGMA foreign_key_check').get();
  if (violations.isNotEmpty) {
    throw StateError('Inventory migration foreign key violation');
  }
}
