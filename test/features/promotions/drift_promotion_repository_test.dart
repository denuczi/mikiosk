import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/promotions/data/drift_promotion_repository.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';

void main() {
  late AppDatabase db;
  late DriftPromotionRepository repository;
  final currency = Currency('USD', 2);
  const device = 'e6835951-c39a-4159-b593-c2e17ac6f8df';
  const now = 1795262400000;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftPromotionRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
  });
  tearDown(() async => db.close());

  PromotionRule rule(
    String id, {
    String? code,
    int rowVersion = 1,
    String name = 'Welcome',
    PromotionScope scope = PromotionScope.order,
    String? targetId,
  }) => PromotionRule(
    id: id,
    name: name,
    code: code,
    scope: scope,
    targetId: targetId,
    kind: PromotionKind.percentage,
    value: 1000,
    currency: currency,
    minimumSubtotalMinor: 0,
    active: true,
    rowVersion: rowVersion,
  );

  test('create, edit and archive retain a versioned record', () async {
    const id = '11111111-1111-4111-8111-111111111111';
    await repository.create(
      rule(id, code: 'WELCOME'),
      deviceId: device,
      timestampUtcMs: now,
    );
    var items = await repository.watchRules().first;
    expect(items.single.code, 'WELCOME');
    expect(items.single.rowVersion, 1);
    await repository.update(
      rule(id, code: 'WELCOME', name: 'Changed'),
      deviceId: device,
      timestampUtcMs: now + 1,
    );
    items = await repository.watchRules().first;
    expect(items.single.rowVersion, 2);
    expect(items.single.name, 'Changed');
    await expectLater(
      repository.update(
        rule(id, rowVersion: 1),
        deviceId: device,
        timestampUtcMs: now + 2,
      ),
      throwsA(isA<PromotionException>()),
    );
    await repository.archive(
      items.single,
      deviceId: device,
      timestampUtcMs: now + 3,
    );
    expect(await repository.watchRules().first, isEmpty);
    final retained = await db
        .customSelect('SELECT deleted_at, row_version FROM discount_rules')
        .get();
    expect(retained.length, 1);
    expect(retained.single.read<int>('row_version'), 3);
    expect(retained.single.read<int?>('deleted_at'), now + 3);
  });

  test(
    'coupon codes remain unique ignoring case and may be reused after archive',
    () async {
      const a = '11111111-1111-4111-8111-111111111111';
      const b = '22222222-2222-4222-8222-222222222222';
      await repository.create(
        rule(a, code: 'SAVE10'),
        deviceId: device,
        timestampUtcMs: now,
      );
      await expectLater(
        repository.create(
          rule(b, code: 'save10'),
          deviceId: device,
          timestampUtcMs: now + 1,
        ),
        throwsA(isA<PromotionException>()),
      );
      expect((await repository.watchRules().first).length, 1);
      await repository.archive(
        rule(a, code: 'SAVE10'),
        deviceId: device,
        timestampUtcMs: now + 2,
      );
      await repository.create(
        rule(b, code: 'SAVE10'),
        deviceId: device,
        timestampUtcMs: now + 3,
      );
      expect((await repository.watchRules().first).single.id, b);
    },
  );

  test(
    'invalid category target aborts insertion without partially saved data',
    () async {
      const id = '11111111-1111-4111-8111-111111111111';
      await expectLater(
        repository.create(
          rule(id, scope: PromotionScope.category, targetId: 'missing'),
          deviceId: device,
          timestampUtcMs: now,
        ),
        throwsA(isA<PromotionException>()),
      );
      expect(await repository.watchRules().first, isEmpty);
    },
  );
}
