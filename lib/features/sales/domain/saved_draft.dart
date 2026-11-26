import '../../../core/domain/money.dart';
import 'draft_cart.dart';

/// A pending, non-fiscal shopping draft. No inventory or money changes occur.
enum DraftStatus { active, parked }

final class SavedDraft {
  const SavedDraft({
    required this.id,
    required this.storeId,
    required this.title,
    required this.status,
    required this.cart,
    required this.createdAtUtcMs,
    required this.updatedAtUtcMs,
    required this.rowVersion,
    this.couponCode,
    this.checkoutLocked = false,
  });

  final String id;
  final String storeId;
  final String title;
  final DraftStatus status;
  final DraftCart cart;
  final String? couponCode;
  final int createdAtUtcMs;
  final int updatedAtUtcMs;
  final int rowVersion;

  /// A persisted checkout must be reconciled before changing this draft.
  final bool checkoutLocked;
}

/// An invalid or incompatible saved draft must never be reset silently.
final class DraftStorageException implements Exception {
  const DraftStorageException(this.message);
  final String message;

  @override
  String toString() => 'DraftStorageException: $message';
}

abstract interface class DraftRepository {
  Future<SavedDraft?> loadActive(String storeId, Currency currency);

  /// Counts parked records without reading their serialized carts.
  Future<int> countParked(String storeId);

  /// Load a bounded page only when the saved-carts panel is visible.
  Future<List<SavedDraft>> listParked(
    String storeId,
    Currency currency, {
    int offset = 0,
    int limit = 30,
  });
  Future<SavedDraft> saveActive(SavedDraft draft);
  Future<SavedDraft> park(SavedDraft active, String title, int updatedAtUtcMs);
  Future<SavedDraft> resume(
    SavedDraft parked, {
    required SavedDraft? emptyActive,
    required int updatedAtUtcMs,
  });
  Future<void> discard(SavedDraft parked);
}
