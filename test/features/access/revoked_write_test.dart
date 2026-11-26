import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/uuid_v7_generator.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/catalog/data/drift_catalog_repository.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';

void main() {
  test('queued catalog write rechecks a revoked owner scope', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database.customSelect('SELECT 1').get();
    const owner = OperatorProfile(
      id: 'owner',
      name: 'Owner',
      role: OperatorRole.owner,
      active: true,
    );
    var current = true;
    final scope = CommercialAccess.session(owner, () => current);
    final repository = DriftCatalogRepository(
      database,
      const UuidV7Generator(),
      access: scope,
    );
    final started = Completer<void>();
    final release = Completer<void>();
    final held = database.transaction(() async {
      started.complete();
      await release.future;
    });
    await started.future;
    try {
      final pending = repository.insertItem(
        CatalogItem(
          id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
          name: 'Product',
          price: Money(100, Currency('USD', 2)),
          categoryId: null,
          barcode: null,
          isActive: true,
          rowVersion: 1,
        ),
        deviceId: 'b88a5525-974b-478c-a2dd-9b1b3b322777',
        timestampUtcMs: 1795305600000,
      );
      final rejected = expectLater(
        pending,
        throwsA(isA<CommercialAccessDenied>()),
      );
      current = false;
      release.complete();
      await held;
      await rejected;
      expect(await database.select(database.catalogProducts).get(), isEmpty);
    } finally {
      if (!release.isCompleted) release.complete();
      await held;
    }
  });
}
