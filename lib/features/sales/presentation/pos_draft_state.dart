import 'package:flutter/foundation.dart';

import '../../../core/data/uuid_v7_generator.dart';
import '../../../core/domain/money.dart';
import '../domain/draft_cart.dart';
import '../domain/saved_draft.dart';

/// Session-local projection of the active durable draft. The screen serializes
/// commands through PosWriteQueue; only successful repository writes publish.
final class PosDraftState {
  PosDraftState(Currency currency)
    : cart = ValueNotifier(DraftCart(currency: currency));

  final ValueNotifier<DraftCart> cart;
  final ValueNotifier<String?> couponCode = ValueNotifier(null);
  SavedDraft? _active;
  bool _disposed = false;

  SavedDraft? get active => _active;

  void replace(SavedDraft? draft, Currency currency) {
    if (_disposed) return;
    _active = draft;
    cart.value = draft?.cart ?? DraftCart(currency: currency);
    couponCode.value = draft?.couponCode;
  }

  Future<void> persist(
    DraftRepository repository,
    String storeId,
    DraftCart next,
    String? coupon,
  ) async {
    final previous = _active;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final saved = await repository.saveActive(
      SavedDraft(
        id: previous?.id ?? const UuidV7Generator().next(),
        storeId: storeId,
        title: previous?.title ?? 'Draft',
        status: DraftStatus.active,
        cart: next,
        couponCode: coupon,
        createdAtUtcMs: previous?.createdAtUtcMs ?? now,
        updatedAtUtcMs: now,
        rowVersion: previous?.rowVersion ?? 0,
      ),
    );
    replace(saved, next.currency);
  }

  Future<void> park(DraftRepository repository, String title) async {
    final draft = _active;
    if (draft == null || draft.cart.isEmpty) {
      throw StateError('No cart available to save');
    }
    final currency = draft.cart.currency;
    await repository.park(
      draft,
      title,
      DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    replace(null, currency);
  }

  Future<void> resume(DraftRepository repository, SavedDraft draft) async {
    if (!cart.value.isEmpty) {
      throw StateError('An active cart must be empty before resuming');
    }
    final saved = await repository.resume(
      draft,
      emptyActive: _active,
      updatedAtUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    replace(saved, draft.cart.currency);
  }

  void dispose() {
    _disposed = true;
    cart.dispose();
    couponCode.dispose();
  }
}

/// Reads only a bounded page, clamping after an item was discarded.
Future<({int total, int offset, List<SavedDraft> items})> loadParkedDraftPage(
  DraftRepository repository,
  String storeId,
  Currency currency, {
  required int offset,
  required int limit,
}) async {
  if (offset < 0 || limit < 1 || limit > 100) {
    throw ArgumentError('Invalid saved-carts page');
  }
  final total = await repository.countParked(storeId);
  final last = total == 0 ? 0 : ((total - 1) ~/ limit) * limit;
  final pageOffset = offset > last ? last : offset;
  final items = await repository.listParked(
    storeId,
    currency,
    offset: pageOffset,
    limit: limit,
  );
  return (total: total, offset: pageOffset, items: items);
}
