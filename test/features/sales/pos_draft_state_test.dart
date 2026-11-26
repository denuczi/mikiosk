import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/sales/domain/draft_cart.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';
import 'package:mikiosk/features/sales/presentation/pos_draft_state.dart';

import '../../support/fake_draft_repository.dart';

void main() {
  final currency = Currency('USD', 2);
  final item = CatalogItem(
    id: 'item',
    name: 'Rice',
    price: Money(175, currency),
    categoryId: null,
    barcode: null,
    isActive: true,
    rowVersion: 1,
  );

  test('publishes only durable snapshots and preserves revision', () async {
    final repository = FakeDraftRepository();
    final state = PosDraftState(currency);
    addTearDown(state.dispose);
    final cart = DraftCart(currency: currency).add(item);
    await state.persist(repository, 'store', cart, 'PROMO');
    expect(state.active!.rowVersion, 1);
    expect(state.couponCode.value, 'PROMO');
    repository.failWrites = true;
    await expectLater(
      state.persist(repository, 'store', cart.add(item), null),
      throwsA(isA<DraftStorageException>()),
    );
    expect(state.cart.value, same(cart));
    expect(state.couponCode.value, 'PROMO');
    expect(state.active!.rowVersion, 1);
    repository.failWrites = false;
    await state.persist(repository, 'store', cart.add(item), null);
    expect(state.cart.value.unitCount, 2);
    expect(state.active!.rowVersion, 2);
  });

  test('park, page clamp and resume preserve durable cart', () async {
    final repository = FakeDraftRepository();
    final state = PosDraftState(currency);
    addTearDown(state.dispose);
    final cart = DraftCart(currency: currency).add(item);
    await state.persist(repository, 'store', cart, null);
    await state.park(repository, 'Saved');
    expect(state.cart.value.isEmpty, isTrue);
    final page = await loadParkedDraftPage(
      repository,
      'store',
      currency,
      offset: 30,
      limit: 30,
    );
    expect(page.total, 1);
    expect(page.offset, 0);
    await state.resume(repository, page.items.single);
    expect(state.cart.value, same(cart));
    expect(state.active!.rowVersion, 3);
    expect(await repository.countParked('store'), 0);
  });

  test('late durable write cannot publish to disposed notifiers', () async {
    final repository = FakeDraftRepository();
    final state = PosDraftState(currency);
    final cart = DraftCart(currency: currency).add(item);
    final pending = state.persist(repository, 'store', cart, null);
    state.dispose();
    await pending;
    expect((await repository.loadActive('store', currency))!.cart, same(cart));
  });
}
