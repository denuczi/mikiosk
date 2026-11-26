import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/features/access/data/commercial_activity_repository.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/domain/commercial_access.dart';

void main() {
  test(
    'activity is bounded, ordered with ties, searchable and owner-only',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      for (var i = 0; i < 42; i++) {
        await db.customStatement(
          'INSERT INTO commercial_audit_events VALUES (?,?,?,?,?,?,?,?)',
          [
            'sale_completed',
            'sale-${i.toString().padLeft(2, '0')}',
            'cashier-id',
            'Cashier %',
            'cashier',
            'owner-id',
            'Historic owner',
            1000,
          ],
        );
      }
      var current = true;
      const owner = OperatorProfile(
        id: 'owner-id',
        name: 'Owner',
        role: OperatorRole.owner,
        active: true,
      );
      const cashier = OperatorProfile(
        id: 'cashier-id',
        name: 'Cashier',
        role: OperatorRole.cashier,
        active: true,
      );
      final repository = CommercialActivityRepository(
        db,
        CommercialAccess.session(owner, () => current),
      );
      final first = await repository.page();
      expect(first, hasLength(41));
      expect(first.first.cursor.resourceId, 'sale-41');
      final next = await repository.page(before: first[39].cursor);
      expect(next.map((row) => row.cursor.resourceId), ['sale-01', 'sale-00']);
      expect(
        (await repository.page(search: 'sale-00')).single.approverName,
        'Historic owner',
      );
      expect(await repository.page(search: '_'), isEmpty);
      expect(await repository.page(search: '%'), hasLength(41));
      expect(await repository.page(kind: 'cash_open'), isEmpty);
      expect(
        await repository.page(bounds: (fromUtcMs: 1001, untilUtcMs: null)),
        isEmpty,
      );
      final forbidden = CommercialActivityRepository(
        db,
        CommercialAccess.session(cashier, () => true),
      );
      await expectLater(
        forbidden.page(),
        throwsA(isA<CommercialAccessDenied>()),
      );
      current = false;
      await expectLater(
        repository.page(),
        throwsA(isA<CommercialAccessDenied>()),
      );
    },
  );
}
