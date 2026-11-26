import 'package:drift/drift.dart';

/// Writes an immutable historical snapshot inside the caller's transaction.
/// Legacy installations have no actor; do not fabricate an identity.
Future<void> recordCommercialEvent(
  GeneratedDatabase db, {
  required String kind,
  required String resourceId,
  required ({String id, String name, String role})? actor,
  ({String id, String name, String role})? approver,
  required int occurredAt,
}) async {
  if (actor == null) return;
  await db.customStatement(
    'INSERT INTO commercial_audit_events(event_kind,resource_id,operator_id,operator_name,operator_role,approver_id,approver_name,occurred_at) VALUES(?,?,?,?,?,?,?,?)',
    [
      kind,
      resourceId,
      actor.id,
      actor.name,
      actor.role,
      approver?.id,
      approver?.name,
      occurredAt,
    ],
  );
}
