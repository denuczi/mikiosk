import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/features/taxes/data/drift_tax_repository.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';

void main() {
  late AppDatabase db;
  late DriftTaxRepository repository;
  const deviceId = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  const at = 1795262400000;
  const primaryId = '11111111-1111-4111-8111-111111111111';
  const secondId = '22222222-2222-4222-8222-222222222222';

  TaxRule rule({
    String id = primaryId,
    String name = 'VAT',
    TaxScope scope = TaxScope.order,
    String? targetId,
    int version = 1,
    bool active = true,
  }) => TaxRule(
    id: id,
    name: name,
    scope: scope,
    targetId: targetId,
    mode: TaxMode.added,
    rateBasisPoints: 2100,
    active: active,
    rowVersion: version,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftTaxRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
  });
  tearDown(() async => db.close());

  test(
    'create, update, archive preserve row and reject stale writers',
    () async {
      await repository.create(rule(), deviceId: deviceId, timestampUtcMs: at);
      var saved = (await repository.watchRules().first).single;
      expect(saved.rateBasisPoints, 2100);
      expect(saved.rowVersion, 1);
      await repository.update(
        rule(name: 'Updated VAT', active: false),
        deviceId: deviceId,
        timestampUtcMs: at + 1,
      );
      saved = (await repository.watchRules().first).single;
      expect(saved.name, 'Updated VAT');
      expect(saved.active, false);
      expect(saved.rowVersion, 2);
      await expectLater(
        repository.update(rule(), deviceId: deviceId, timestampUtcMs: at + 2),
        throwsA(isA<TaxException>()),
      );
      await repository.archive(
        saved,
        deviceId: deviceId,
        timestampUtcMs: at + 3,
      );
      expect(await repository.watchRules().first, isEmpty);
      final retained = await db
          .customSelect('SELECT deleted_at, row_version FROM tax_rule_records')
          .getSingle();
      expect(retained.read<int>('row_version'), 3);
      expect(retained.read<int?>('deleted_at'), at + 3);
    },
  );

  test('invalid product/category target is rejected atomically', () async {
    await expectLater(
      repository.create(
        rule(scope: TaxScope.product, targetId: 'missing'),
        deviceId: deviceId,
        timestampUtcMs: at,
      ),
      throwsA(isA<TaxException>()),
    );
    expect(await repository.watchRules().first, isEmpty);
    await expectLater(
      repository.create(
        rule(id: secondId, scope: TaxScope.category, targetId: 'missing'),
        deviceId: deviceId,
        timestampUtcMs: at,
      ),
      throwsA(isA<TaxException>()),
    );
    expect(await repository.watchRules().first, isEmpty);
  });
}
