import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/history_date_range.dart';
import '../domain/access_policy.dart';
import '../domain/commercial_access.dart';

typedef ActivityCursor = ({int occurredAt, String kind, String resourceId});

final class CommercialActivity {
  const CommercialActivity({
    required this.cursor,
    required this.operatorName,
    required this.operatorRole,
    required this.approverName,
  });

  final ActivityCursor cursor;
  final String operatorName, operatorRole;
  final String? approverName;
}

/// Only returns a bounded page of the immutable commercial journal.
/// This is installation-wide history; a commercial restore replaces it too.
final class CommercialActivityRepository {
  const CommercialActivityRepository(this._db, this._access);

  final AppDatabase _db;
  final CommercialAccess _access;
  static const pageSize = 40;

  Future<List<CommercialActivity>> page({
    String search = '',
    String? kind,
    HistoryDateBounds bounds = (fromUtcMs: null, untilUtcMs: null),
    ActivityCursor? before,
  }) async {
    _access.require(AccessAction.manageAccess);
    final text = search.trim();
    if (text.length > 80) {
      throw const FormatException('Invalid activity filter');
    }
    final clauses = <String>[];
    final variables = <Variable<Object>>[];
    if (kind != null) {
      clauses.add('event_kind=?');
      variables.add(Variable.withString(kind));
    }
    if (text.isNotEmpty) {
      clauses.add('''(instr(lower(operator_name),lower(?))>0 OR
        instr(lower(operator_id),lower(?))>0 OR
        instr(lower(coalesce(approver_name,'')),lower(?))>0 OR
        instr(lower(resource_id),lower(?))>0)''');
      variables.addAll(List.generate(4, (_) => Variable.withString(text)));
    }
    if (bounds.fromUtcMs case final from?) {
      clauses.add('occurred_at>=?');
      variables.add(Variable.withInt(from));
    }
    if (bounds.untilUtcMs case final until?) {
      clauses.add('occurred_at<?');
      variables.add(Variable.withInt(until));
    }
    if (before != null) {
      clauses.add('(occurred_at,event_kind,resource_id)<(?,?,?)');
      variables.addAll([
        Variable.withInt(before.occurredAt),
        Variable.withString(before.kind),
        Variable.withString(before.resourceId),
      ]);
    }
    variables.add(Variable.withInt(pageSize + 1));
    final where = clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
    final rows = await _db.customSelect('''
SELECT occurred_at,event_kind,resource_id,operator_name,operator_role,approver_name
FROM commercial_audit_events $where
ORDER BY occurred_at DESC,event_kind DESC,resource_id DESC LIMIT ?
''', variables: variables).get();
    _access.require(AccessAction.manageAccess);
    return [
      for (final row in rows)
        CommercialActivity(
          cursor: (
            occurredAt: row.read<int>('occurred_at'),
            kind: row.read<String>('event_kind'),
            resourceId: row.read<String>('resource_id'),
          ),
          operatorName: row.read<String>('operator_name'),
          operatorRole: row.read<String>('operator_role'),
          approverName: row.readNullable<String>('approver_name'),
        ),
    ];
  }
}
