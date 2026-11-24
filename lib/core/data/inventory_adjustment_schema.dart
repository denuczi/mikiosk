import 'package:drift/drift.dart';

/// Additional immutable metadata for deliberate merchant stock operations.
/// Historical adjustments without a reason retain their original meaning.
Future<void> createInventoryAdjustmentDetails(
  GeneratedDatabase database,
) async {
  await database.customStatement('''
CREATE TABLE inventory_adjustment_details (
 movement_id INTEGER PRIMARY KEY REFERENCES inventory_movements(id) ON DELETE RESTRICT,
 operation TEXT NOT NULL CHECK (operation IN ('receipt', 'adjustment')),
 reason TEXT NOT NULL CHECK (length(trim(reason)) BETWEEN 1 AND 240)
)
''');
  await database.customStatement('''
CREATE TRIGGER inventory_details_validate BEFORE INSERT ON inventory_adjustment_details
WHEN NOT EXISTS (
 SELECT 1 FROM inventory_movements m WHERE m.id = NEW.movement_id
 AND m.kind = 'adjustment'
 AND (NEW.operation = 'adjustment' OR m.resulting_steps > m.previous_steps)
)
BEGIN SELECT RAISE(ABORT, 'Invalid inventory adjustment details'); END
''');
  for (final operation in ['UPDATE', 'DELETE']) {
    await database.customStatement('''
CREATE TRIGGER inventory_details_no_${operation.toLowerCase()}
BEFORE $operation ON inventory_adjustment_details
BEGIN SELECT RAISE(ABORT, 'Inventory adjustment details are immutable'); END
''');
  }
}
