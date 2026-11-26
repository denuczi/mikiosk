import 'dart:io';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/core/domain/quantity.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/sales/data/drift_draft_repository.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/price_calculation.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/settings/data/drift_store_configuration_repository.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';

void main() {
  final currency = Currency('USD', 2);
  const storeId = '59f819be-b15b-4717-b4b3-a09af110feba';
  const draftId = '69f819be-b15b-4717-b4b3-a09af110feba';
  const anotherId = '79f819be-b15b-4717-b4b3-a09af110feba';
  final product = CatalogItem(
    id: 'product-1',
    name: 'Coffee',
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
    unit: QuantityUnit.kilogram,
    price: Money(1234, currency),
  );

  SavedDraft makeDraft({String id = draftId, DraftCart? cart}) => SavedDraft(
    id: id,
    storeId: storeId,
    title: 'Draft',
    status: DraftStatus.active,
    cart:
        cart ??
        DraftCart(currency: currency)
            .add(product)
            .withQuantity('product-1', 375)
            .withOrderDiscount(DiscountRate(500)),
    couponCode: 'SALE2026',
    createdAtUtcMs: 1000,
    updatedAtUtcMs: 1000,
    rowVersion: 0,
  );

  late Directory directory;
  late AppDatabase db;
  late DriftDraftRepository repository;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('mikiosk_drafts_');
    db = AppDatabase(NativeDatabase(File('${directory.path}/mikiosk.sqlite')));
    repository = DriftDraftRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    await DriftStoreConfigurationRepository(
      db,
      access: const CommercialAccess.unprotected(),
    ).create(
      StoreConfiguration(
        id: storeId,
        businessName: 'Corner shop',
        countryPackId: 'generic',
        countryPackVersion: 1,
        currencyCode: 'USD',
        locale: 'en',
        deviceId: 'e6835951-c39a-4159-b593-c2e17ac6f8df',
        createdAtUtcMs: 1000,
        updatedAtUtcMs: 1000,
        rowVersion: 1,
      ),
    );
  });
  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('committed drafts survive database close and reopen', () async {
    final first = await repository.saveActive(makeDraft());
    expect(first.rowVersion, 1);
    await db.close();
    db = AppDatabase(NativeDatabase(File('${directory.path}/mikiosk.sqlite')));
    repository = DriftDraftRepository(
      db,
      access: const CommercialAccess.unprotected(),
    );
    final saved = (await repository.loadActive(storeId, currency))!;
    expect(saved.cart.lines['product-1']!.quantity, 375);
    expect(saved.cart.lines['product-1']!.unit, QuantityUnit.kilogram);
    expect(saved.cart.lines['product-1']!.unitPrice.minorUnits, 1234);
    expect(saved.cart.orderDiscount.basisPoints, 500);
    expect(saved.couponCode, 'SALE2026');
  });

  test('saving an obsolete version cannot overwrite new edits', () async {
    final one = await repository.saveActive(makeDraft());
    final update = SavedDraft(
      id: one.id,
      storeId: one.storeId,
      title: one.title,
      status: DraftStatus.active,
      cart: one.cart.clear(),
      couponCode: null,
      createdAtUtcMs: one.createdAtUtcMs,
      updatedAtUtcMs: 2000,
      rowVersion: one.rowVersion,
    );
    await repository.saveActive(update);
    await expectLater(
      repository.saveActive(update),
      throwsA(isA<DraftStorageException>()),
    );
    expect(
      (await repository.loadActive(storeId, currency))!.cart.isEmpty,
      isTrue,
    );
    await expectLater(
      repository.saveActive(makeDraft(id: anotherId)),
      throwsA(isA<Exception>()),
    );
  });

  test('parking and resuming are atomic and scoped to the store', () async {
    final active = await repository.saveActive(makeDraft());
    final parked = await repository.park(active, 'Coffee customer', 3000);
    expect(await repository.loadActive(storeId, currency), isNull);
    expect(
      (await repository.listParked(storeId, currency)).single.title,
      'Coffee customer',
    );
    final empty = await repository.saveActive(
      makeDraft(
        id: anotherId,
        cart: DraftCart(currency: currency),
      ),
    );
    final resumed = await repository.resume(
      parked,
      emptyActive: empty,
      updatedAtUtcMs: 4000,
    );
    expect(resumed.rowVersion, 3);
    expect(resumed.cart.lines.values.single.quantity, 375);
    expect((await repository.listParked(storeId, currency)), isEmpty);
    expect((await repository.loadActive(storeId, currency))!.id, draftId);
  });

  test(
    'parked counts are store scoped and pages have stable ordering',
    () async {
      final first = await repository.saveActive(makeDraft());
      await repository.park(first, 'First', 3000);
      final second = await repository.saveActive(makeDraft(id: anotherId));
      await repository.park(second, 'Second', 3000);
      expect(await repository.countParked(storeId), 2);
      expect(await repository.countParked('unknown-store'), 0);
      final page1 = await repository.listParked(storeId, currency, limit: 1);
      final page2 = await repository.listParked(
        storeId,
        currency,
        offset: 1,
        limit: 1,
      );
      expect(page1.single.id, draftId);
      expect(page2.single.id, anotherId);
      await expectLater(
        repository.listParked(storeId, currency, limit: 101),
        throwsArgumentError,
      );
      await repository.discard(page2.single);
      expect(await repository.countParked(storeId), 1);
    },
  );

  test('counting parked drafts does not deserialize corrupt snapshots', () async {
    final first = await repository.saveActive(makeDraft());
    await repository.park(first, 'Corrupt parked draft', 3000);
    await db.customStatement(
      'DROP TRIGGER currency_guard_saved_draft_records_update',
    );
    await db.customStatement(
      "UPDATE saved_draft_records SET payload = '{bad_json' WHERE id = '$draftId'",
    );
    expect(await repository.countParked(storeId), 1);
    expect(await repository.loadActive(storeId, currency), isNull);
    await expectLater(
      repository.listParked(storeId, currency),
      throwsA(isA<DraftStorageException>()),
    );
    expect(await repository.countParked(storeId), 1);
  });

  test('corrupt saved payload stops restoration without silently deleting it', () async {
    await repository.saveActive(makeDraft());
    final corrupt =
        "UPDATE saved_draft_records SET payload = '{bad_json' WHERE id = '$draftId'";
    await expectLater(db.customStatement(corrupt), throwsA(anything));
    // Simulate corruption predating the new guard; restoration must still fail
    // closed rather than silently deleting the saved draft.
    await db.customStatement(
      'DROP TRIGGER currency_guard_saved_draft_records_update',
    );
    await db.customStatement(corrupt);
    await expectLater(
      repository.loadActive(storeId, currency),
      throwsA(isA<DraftStorageException>()),
    );
    final remaining = await db
        .customSelect('SELECT COUNT(*) AS total FROM saved_draft_records')
        .getSingle();
    expect(remaining.read<int>('total'), 1);
  });
}
