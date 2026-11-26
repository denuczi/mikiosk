import 'package:drift/drift.dart';

// SQLite REPLACE can bypass DELETE triggers when recursive_triggers is off.
const commercialAuditNoReplaceStatement = """CREATE TRIGGER commercial_audit_no_replace BEFORE INSERT ON commercial_audit_events
    WHEN EXISTS (SELECT 1 FROM commercial_audit_events WHERE event_kind=NEW.event_kind AND resource_id=NEW.resource_id)
    BEGIN SELECT RAISE(ABORT, 'Immutable commercial audit'); END""";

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
  commercialAuditNoReplaceStatement,
];

Future<void> createCommercialAuditSchema(GeneratedDatabase db) async {
  for (final statement in commercialAuditSchemaStatements) {
    await db.customStatement(statement);
  }
}
