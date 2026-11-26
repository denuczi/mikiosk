import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/sales/domain/saved_draft.dart';

/// In-memory test double that preserves the optimistic write contract.
final class FakeDraftRepository implements DraftRepository {
  final Map<String, SavedDraft> records = {};
  bool failWrites = false;
  int parkedListReads = 0;
  int parkedCountReads = 0;

  @override
  Future<SavedDraft?> loadActive(String storeId, Currency currency) async {
    return records.values
        .where((d) => d.storeId == storeId && d.status == DraftStatus.active)
        .firstOrNull;
  }

  @override
  Future<int> countParked(String storeId) async {
    parkedCountReads++;
    return records.values
        .where((d) => d.storeId == storeId && d.status == DraftStatus.parked)
        .length;
  }

  @override
  Future<List<SavedDraft>> listParked(
    String storeId,
    Currency currency, {
    int offset = 0,
    int limit = 30,
  }) async {
    parkedListReads++;
    final rows =
        records.values
            .where(
              (d) => d.storeId == storeId && d.status == DraftStatus.parked,
            )
            .toList()
          ..sort((a, b) {
            final byDate = b.updatedAtUtcMs.compareTo(a.updatedAtUtcMs);
            return byDate == 0 ? a.id.compareTo(b.id) : byDate;
          });
    return rows.skip(offset).take(limit).toList();
  }

  @override
  Future<SavedDraft> saveActive(SavedDraft draft) async {
    if (failWrites) throw const DraftStorageException('Simulated disk failure');
    final existing = records[draft.id];
    if ((existing?.rowVersion ?? 0) != draft.rowVersion ||
        records.values.any(
          (d) =>
              d.id != draft.id &&
              d.status == DraftStatus.active &&
              d.storeId == draft.storeId,
        )) {
      throw const DraftStorageException('Concurrent modification');
    }
    final next = SavedDraft(
      id: draft.id,
      storeId: draft.storeId,
      title: draft.title,
      status: DraftStatus.active,
      cart: draft.cart,
      couponCode: draft.couponCode,
      createdAtUtcMs: draft.createdAtUtcMs,
      updatedAtUtcMs: draft.updatedAtUtcMs,
      rowVersion: draft.rowVersion + 1,
    );
    records[next.id] = next;
    return next;
  }

  @override
  Future<SavedDraft> park(
    SavedDraft active,
    String title,
    int updatedAtUtcMs,
  ) async {
    if (failWrites || records[active.id]?.rowVersion != active.rowVersion) {
      throw const DraftStorageException('Concurrent modification');
    }
    final next = SavedDraft(
      id: active.id,
      storeId: active.storeId,
      title: title,
      status: DraftStatus.parked,
      cart: active.cart,
      couponCode: active.couponCode,
      createdAtUtcMs: active.createdAtUtcMs,
      updatedAtUtcMs: updatedAtUtcMs,
      rowVersion: active.rowVersion + 1,
    );
    records[next.id] = next;
    return next;
  }

  @override
  Future<SavedDraft> resume(
    SavedDraft parked, {
    required SavedDraft? emptyActive,
    required int updatedAtUtcMs,
  }) async {
    if (failWrites ||
        records[parked.id]?.rowVersion != parked.rowVersion ||
        (emptyActive != null && !emptyActive.cart.isEmpty)) {
      throw const DraftStorageException('Cannot resume');
    }
    if (emptyActive != null) records.remove(emptyActive.id);
    final next = SavedDraft(
      id: parked.id,
      storeId: parked.storeId,
      title: parked.title,
      status: DraftStatus.active,
      cart: parked.cart,
      couponCode: parked.couponCode,
      createdAtUtcMs: parked.createdAtUtcMs,
      updatedAtUtcMs: updatedAtUtcMs,
      rowVersion: parked.rowVersion + 1,
    );
    records[next.id] = next;
    return next;
  }

  @override
  Future<void> discard(SavedDraft parked) async {
    if (failWrites || records[parked.id]?.rowVersion != parked.rowVersion) {
      throw const DraftStorageException('Cannot delete');
    }
    records.remove(parked.id);
  }
}
