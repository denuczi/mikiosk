import 'dart:convert';

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../domain/draft_cart.dart';
import '../domain/price_calculation.dart';
import '../domain/saved_draft.dart';

/// Serialized snapshots deliberately have no dependency on live product rows.
/// Archiving or repricing the catalog never changes a saved draft.
final class DriftDraftRepository implements DraftRepository {
  const DriftDraftRepository(
    this._db, {
    this._currencyEpoch = 0,
    required this._access,
  });
  final CommercialAccess _access;
  final int _currencyEpoch;

  final AppDatabase _db;

  @override
  Future<SavedDraft?> loadActive(String storeId, Currency currency) =>
      _db.transaction(() async {
        _access.require(AccessAction.useSavedCarts);
        final rows =
            await (_db.select(_db.savedDraftRecords)..where(
                  (row) =>
                      row.storeId.equals(storeId) & row.state.equals('active'),
                ))
                .get();
        if (rows.length > 1) {
          throw const DraftStorageException('Multiple active drafts');
        }
        final attempts = _db.checkoutAttemptRecords;
        final pending =
            await (_db.selectOnly(attempts)
                  ..addColumns([attempts.draftId])
                  ..where(
                    attempts.storeId.equals(storeId) &
                        attempts.state.equals('open'),
                  ))
                .getSingleOrNull();
        if (pending != null &&
            (rows.isEmpty ||
                rows.single.id != pending.read(attempts.draftId))) {
          throw const DraftStorageException('Checkout draft is missing');
        }
        return rows.isEmpty
            ? null
            : _decode(rows.single, currency, checkoutLocked: pending != null);
      });

  @override
  Future<int> countParked(String storeId) async {
    _access.require(AccessAction.useSavedCarts);
    final table = _db.savedDraftRecords;
    final count = countAll();
    final row =
        await (_db.selectOnly(table)
              ..addColumns([count])
              ..where(
                table.storeId.equals(storeId) & table.state.equals('parked'),
              ))
            .getSingle();
    _access.require(AccessAction.useSavedCarts);
    return row.read(count)!;
  }

  @override
  Future<List<SavedDraft>> listParked(
    String storeId,
    Currency currency, {
    int offset = 0,
    int limit = 30,
  }) async {
    _access.require(AccessAction.useSavedCarts);
    if (offset < 0 || limit < 1 || limit > 100) {
      throw ArgumentError('Invalid saved-carts page');
    }
    final rows =
        await (_db.select(_db.savedDraftRecords)
              ..where(
                (row) =>
                    row.storeId.equals(storeId) & row.state.equals('parked'),
              )
              ..orderBy([
                (row) => OrderingTerm.desc(row.updatedAt),
                (row) => OrderingTerm.asc(row.id),
              ])
              ..limit(limit, offset: offset))
            .get();
    _access.require(AccessAction.useSavedCarts);
    return List.unmodifiable(rows.map((row) => _decode(row, currency)));
  }

  @override
  Future<SavedDraft> saveActive(SavedDraft draft) => _db.transaction(() async {
    _access.require(AccessAction.useSavedCarts);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    if (draft.status != DraftStatus.active) {
      throw StateError('Only active drafts can be saved');
    }
    if (!_access.allows(AccessAction.manageCatalog)) {
      await _validateOperationalDraft(draft);
    }
    final payload = _encode(draft.cart);
    final coupon = _validatedCoupon(draft.couponCode);
    if (draft.rowVersion == 0) {
      await _db
          .into(_db.savedDraftRecords)
          .insert(
            SavedDraftRecordsCompanion.insert(
              id: draft.id,
              storeId: draft.storeId,
              title: draft.title,
              state: 'active',
              payload: payload,
              couponCode: Value(coupon),
              createdAt: draft.createdAtUtcMs,
              updatedAt: draft.updatedAtUtcMs,
              rowVersion: 1,
            ),
          );
    } else {
      final rows =
          await (_db.update(_db.savedDraftRecords)..where(
                (row) =>
                    row.id.equals(draft.id) &
                    row.storeId.equals(draft.storeId) &
                    row.state.equals('active') &
                    row.rowVersion.equals(draft.rowVersion),
              ))
              .write(
                SavedDraftRecordsCompanion(
                  payload: Value(payload),
                  couponCode: Value(coupon),
                  updatedAt: Value(draft.updatedAtUtcMs),
                  rowVersion: Value(draft.rowVersion + 1),
                ),
              );
      if (rows != 1) {
        throw const DraftStorageException(
          'Draft was changed by another session',
        );
      }
    }
    return SavedDraft(
      id: draft.id,
      storeId: draft.storeId,
      title: draft.title,
      status: draft.status,
      cart: draft.cart,
      couponCode: coupon,
      createdAtUtcMs: draft.createdAtUtcMs,
      updatedAtUtcMs: draft.updatedAtUtcMs,
      rowVersion: draft.rowVersion + 1,
    );
  });

  @override
  Future<SavedDraft> park(
    SavedDraft active,
    String title,
    int updatedAtUtcMs,
  ) => _db.transaction(() async {
    _access.require(AccessAction.useSavedCarts);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    final trimmed = title.trim();
    if (active.status != DraftStatus.active ||
        active.cart.isEmpty ||
        trimmed.isEmpty ||
        trimmed.length > 120 ||
        RegExp(r'[\x00-\x1F\x7F]').hasMatch(trimmed)) {
      throw const DraftStorageException('Invalid parked draft');
    }
    final count =
        await (_db.update(_db.savedDraftRecords)..where(
              (row) =>
                  row.id.equals(active.id) &
                  row.storeId.equals(active.storeId) &
                  row.state.equals('active') &
                  row.rowVersion.equals(active.rowVersion),
            ))
            .write(
              SavedDraftRecordsCompanion(
                title: Value(trimmed),
                state: const Value('parked'),
                updatedAt: Value(updatedAtUtcMs),
                rowVersion: Value(active.rowVersion + 1),
              ),
            );
    if (count != 1) throw const DraftStorageException('Draft was changed');
    return SavedDraft(
      id: active.id,
      storeId: active.storeId,
      title: trimmed,
      status: DraftStatus.parked,
      cart: active.cart,
      couponCode: active.couponCode,
      createdAtUtcMs: active.createdAtUtcMs,
      updatedAtUtcMs: updatedAtUtcMs,
      rowVersion: active.rowVersion + 1,
    );
  });

  @override
  Future<SavedDraft> resume(
    SavedDraft parked, {
    required SavedDraft? emptyActive,
    required int updatedAtUtcMs,
  }) async {
    _access.require(AccessAction.useSavedCarts);
    if (parked.status != DraftStatus.parked ||
        (emptyActive != null &&
            (emptyActive.storeId != parked.storeId ||
                !emptyActive.cart.isEmpty))) {
      throw const DraftStorageException('Current draft must be empty');
    }
    await _db.transaction(() async {
      _access.require(AccessAction.useSavedCarts);
      await requireCurrencyEpoch(_db, _currencyEpoch);
      if (emptyActive != null) {
        final removed =
            await (_db.delete(_db.savedDraftRecords)..where(
                  (row) =>
                      row.id.equals(emptyActive.id) &
                      row.storeId.equals(parked.storeId) &
                      row.state.equals('active') &
                      row.rowVersion.equals(emptyActive.rowVersion),
                ))
                .go();
        if (removed != 1) {
          throw const DraftStorageException('Active draft was changed');
        }
      }
      final updated =
          await (_db.update(_db.savedDraftRecords)..where(
                (row) =>
                    row.id.equals(parked.id) &
                    row.storeId.equals(parked.storeId) &
                    row.state.equals('parked') &
                    row.rowVersion.equals(parked.rowVersion),
              ))
              .write(
                SavedDraftRecordsCompanion(
                  state: const Value('active'),
                  updatedAt: Value(updatedAtUtcMs),
                  rowVersion: Value(parked.rowVersion + 1),
                ),
              );
      if (updated != 1) {
        throw const DraftStorageException('Parked draft was changed');
      }
    });
    return SavedDraft(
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
  }

  @override
  Future<void> discard(SavedDraft parked) => _db.transaction(() async {
    _access.require(AccessAction.useSavedCarts);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    if (parked.status != DraftStatus.parked) {
      throw StateError('Only parked drafts can be discarded');
    }
    final removed =
        await (_db.delete(_db.savedDraftRecords)..where(
              (row) =>
                  row.id.equals(parked.id) &
                  row.storeId.equals(parked.storeId) &
                  row.state.equals('parked') &
                  row.rowVersion.equals(parked.rowVersion),
            ))
            .go();
    if (removed != 1) throw const DraftStorageException('Draft was changed');
  });

  /// Cashiers can preserve an existing captured price or use the current
  /// catalog price. Discounts are proposals until checkout authorization; prices stay validated.
  /// Only new or repriced lines need catalog reads; ordinary quantity changes
  /// use the single indexed active-draft read.
  Future<void> _validateOperationalDraft(SavedDraft draft) async {
    DraftCart? previous;
    if (draft.rowVersion != 0) {
      final row =
          await (_db.select(_db.savedDraftRecords)..where(
                (row) =>
                    row.id.equals(draft.id) &
                    row.storeId.equals(draft.storeId) &
                    row.state.equals('active') &
                    row.rowVersion.equals(draft.rowVersion),
              ))
              .getSingleOrNull();
      if (row == null) {
        throw const DraftStorageException(
          'Draft was changed by another session',
        );
      }
      previous = _decode(row, draft.cart.currency).cart;
    }
    if (draft.cart.orderDiscount.basisPoints != 0 &&
        draft.cart.orderDiscount.basisPoints !=
            previous?.orderDiscount.basisPoints) {
      if (!_access.canRequest(AccessAction.manualDiscount)) {
        _access.require(AccessAction.manualDiscount);
      }
    }
    final changed = <String, DraftCartLine>{};
    for (final entry in draft.cart.lines.entries) {
      final line = entry.value;
      if (entry.key != line.productId ||
          line.unitPrice.currency != draft.cart.currency) {
        throw const DraftStorageException('Invalid draft line');
      }
      final old = previous?.lines[entry.key];
      if (line.discount.basisPoints != 0 &&
          line.discount.basisPoints != old?.discount.basisPoints) {
        if (!_access.canRequest(AccessAction.manualDiscount)) {
          _access.require(AccessAction.manualDiscount);
        }
      }
      if (old != null &&
          (line.name != old.name ||
              line.categoryId != old.categoryId ||
              line.unit != old.unit)) {
        throw const DraftStorageException('Invalid captured product');
      }
      if (old == null || line.unitPrice != old.unitPrice) {
        changed[entry.key] = line;
      }
    }
    final ids = changed.keys.toList(growable: false);
    for (var offset = 0; offset < ids.length; offset += 128) {
      final end = offset + 128 < ids.length ? offset + 128 : ids.length;
      final chunk = ids.sublist(offset, end);
      final products =
          await (_db.select(_db.catalogProducts)..where(
                (row) =>
                    row.id.isIn(chunk) &
                    row.deletedAt.isNull() &
                    row.isActive.equals(true),
              ))
              .get();
      if (products.length != chunk.length) {
        throw const DraftStorageException('Product is no longer available');
      }
      for (final product in products) {
        final line = changed[product.id]!;
        if (product.priceMinor != line.unitPrice.minorUnits ||
            product.currencyCode != draft.cart.currency.code ||
            product.currencyFractionDigits !=
                draft.cart.currency.fractionDigits ||
            product.unitCode != line.unit.code ||
            (previous?.lines[product.id] == null &&
                (product.name != line.name ||
                    product.categoryId != line.categoryId))) {
          throw const DraftStorageException(
            'Captured product price or details changed',
          );
        }
      }
    }
  }

  String _encode(DraftCart cart) {
    cart.priceBreakdown; // Reject arithmetic overflow before writing anything.
    return jsonEncode({
      'schema': 1,
      'currency': cart.currency.code,
      'fractionDigits': cart.currency.fractionDigits,
      'orderDiscount': cart.orderDiscount.basisPoints,
      'lines': [
        for (final line in cart.lines.values)
          {
            'productId': line.productId,
            'name': line.name,
            'categoryId': line.categoryId,
            'priceMinor': line.unitPrice.minorUnits,
            'unit': line.unit.code,
            'quantity': line.quantity,
            'discount': line.discount.basisPoints,
          },
      ],
    });
  }

  SavedDraft _decode(
    SavedDraftRecord row,
    Currency currency, {
    bool checkoutLocked = false,
  }) {
    try {
      if (row.state != 'active' && row.state != 'parked') {
        throw const FormatException('Unknown draft state');
      }
      final payload = jsonDecode(row.payload) as Map<String, dynamic>;
      if (payload['schema'] != 1 ||
          payload['currency'] != currency.code ||
          payload['fractionDigits'] != currency.fractionDigits) {
        throw const FormatException('Incompatible draft snapshot');
      }
      final values = payload['lines'] as List<dynamic>;
      if (values.length > 10000) {
        throw const FormatException('Draft is too large');
      }
      final lines = <String, DraftCartLine>{};
      for (final value in values) {
        final data = value as Map<String, dynamic>;
        final productId = data['productId'] as String;
        final name = data['name'] as String;
        if (productId.isEmpty ||
            productId.length > 100 ||
            name.trim().isEmpty ||
            name.length > 120 ||
            lines.containsKey(productId)) {
          throw const FormatException('Invalid or duplicate draft line');
        }
        lines[productId] = DraftCartLine(
          productId: productId,
          name: name,
          categoryId: data['categoryId'] as String?,
          unitPrice: Money(data['priceMinor'] as int, currency),
          quantity: data['quantity'] as int,
          unit: QuantityUnit.fromCode(data['unit'] as String),
          discount: DiscountRate(data['discount'] as int),
        );
      }
      final cart = DraftCart(
        currency: currency,
        lines: lines,
        orderDiscount: DiscountRate(payload['orderDiscount'] as int),
      );
      cart.priceBreakdown; // Verify monetary bounds before exposing the draft.
      return SavedDraft(
        id: row.id,
        storeId: row.storeId,
        title: row.title,
        status: row.state == 'active' ? DraftStatus.active : DraftStatus.parked,
        cart: cart,
        couponCode: _validatedCoupon(row.couponCode),
        createdAtUtcMs: row.createdAt,
        updatedAtUtcMs: row.updatedAt,
        rowVersion: row.rowVersion,
        checkoutLocked: checkoutLocked,
      );
    } on Object catch (error) {
      throw DraftStorageException('Cannot read draft ${row.id}: $error');
    }
  }

  String? _validatedCoupon(String? code) {
    if (code == null) {
      return null;
    }
    if (!RegExp(r'^[A-Z0-9_-]{4,32}$').hasMatch(code)) {
      throw const DraftStorageException('Invalid coupon code');
    }
    return code;
  }
}
