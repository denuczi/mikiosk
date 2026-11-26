import 'package:drift/drift.dart';

const commercialAuditSchemaStatements = <String>[
  """CREATE TABLE commercial_audit_events (
    event_kind TEXT NOT NULL, resource_id TEXT NOT NULL,
    operator_id TEXT NOT NULL, operator_name TEXT NOT NULL,
    operator_role TEXT NOT NULL CHECK(operator_role IN ('owner','cashier')),
    approver_id TEXT, approver_name TEXT,
    occurred_at INTEGER NOT NULL,
    CHECK((approver_id IS NULL) = (approver_name IS NULL)),
    PRIMARY KEY(event_kind, resource_id)
  )""",
  'CREATE INDEX commercial_audit_history ON commercial_audit_events(occurred_at DESC)',
  """CREATE TRIGGER commercial_audit_immutable_update BEFORE UPDATE ON commercial_audit_events
    BEGIN SELECT RAISE(ABORT, 'Immutable commercial audit'); END""",
  """CREATE TRIGGER commercial_audit_immutable_delete BEFORE DELETE ON commercial_audit_events
    BEGIN SELECT RAISE(ABORT, 'Immutable commercial audit'); END""",
];

Future<void> createCommercialAuditSchema(GeneratedDatabase db) async {
  for (final statement in commercialAuditSchemaStatements) {
    await db.customStatement(statement);
  }
}
