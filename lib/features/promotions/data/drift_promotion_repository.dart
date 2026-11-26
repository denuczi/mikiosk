import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/money.dart';
import '../domain/promotion_repository.dart';
import '../domain/promotion_rule.dart';

/// All writes use optimistic row versions and retain archived definitions.
final class DriftPromotionRepository implements PromotionRepository {
  const DriftPromotionRepository(
    this._db, {
    this._currencyEpoch = 0,
    required this._access,
  });
  final CommercialAccess _access;
  final int _currencyEpoch;

  DriftPromotionRepository forCurrencyEpoch(int epoch) =>
      DriftPromotionRepository(_db, currencyEpoch: epoch, access: _access);
  final AppDatabase _db;

  PromotionRule _map(DiscountRule row) => PromotionRule(
    id: row.id,
    name: row.name,
    code: row.couponCode,
    scope: PromotionScope.values.byName(row.scope),
    targetId: row.targetId,
    kind: PromotionKind.values.byName(row.kind),
    value: row.value,
    currency: Currency(row.currencyCode, row.currencyFractionDigits),
    minimumSubtotalMinor: row.minimumSubtotalMinor,
    startsAtUtcMs: row.startsAt,
    endsAtUtcMs: row.endsAt,
    active: row.isActive,
    rowVersion: row.rowVersion,
  );

  /// A fresh database read for transactional checkout, not a stream cache.
  Future<List<PromotionRule>> readRules() async {
    _access.require(AccessAction.sell);
    final rows = await (_db.select(
      _db.discountRules,
    )..where((row) => row.deletedAt.isNull())).get();
    return List.unmodifiable(rows.map(_map));
  }

  @override
  Stream<List<PromotionRule>> watchRules() {
    _access.require(AccessAction.sell);
    return (_db.select(_db.discountRules)
          ..where((row) => row.deletedAt.isNull())
          ..orderBy([(row) => OrderingTerm.asc(row.name)]))
        .watch()
        .map((rows) => List<PromotionRule>.unmodifiable(rows.map(_map)));
  }

  Future<void> _validateTarget(PromotionRule rule) async {
    if (rule.scope == PromotionScope.order) {
      return;
    }
    if (rule.scope == PromotionScope.category) {
      final match =
          await (_db.select(_db.catalogCategories)..where(
                (row) => row.id.equals(rule.targetId!) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (match == null) {
        throw const PromotionException(PromotionFailure.invalidTarget);
      }
    } else {
      final match =
          await (_db.select(_db.catalogProducts)..where(
                (row) => row.id.equals(rule.targetId!) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (match == null) {
        throw const PromotionException(PromotionFailure.invalidTarget);
      }
    }
  }

  DiscountRulesCompanion _fields(
    PromotionRule rule,
    String deviceId,
    int now, {
    int? nextVersion,
  }) => DiscountRulesCompanion(
    name: Value(rule.name),
    couponCode: Value(rule.code),
    scope: Value(rule.scope.name),
    targetId: Value(rule.targetId),
    kind: Value(rule.kind.name),
    value: Value(rule.value),
    currencyCode: Value(rule.currency.code),
    currencyFractionDigits: Value(rule.currency.fractionDigits),
    minimumSubtotalMinor: Value(rule.minimumSubtotalMinor),
    startsAt: Value(rule.startsAtUtcMs),
    endsAt: Value(rule.endsAtUtcMs),
    isActive: Value(rule.active),
    deviceId: Value(deviceId),
    updatedAt: Value(now),
    rowVersion: nextVersion == null ? const Value.absent() : Value(nextVersion),
  );

  Future<void> _assertCodeAvailable(PromotionRule rule) async {
    if (rule.code == null) {
      return;
    }
    final existing = await _db
        .customSelect(
          'SELECT id FROM discount_rules WHERE coupon_code = ? COLLATE NOCASE '
          'AND deleted_at IS NULL AND id != ? LIMIT 1',
          variables: [
            Variable.withString(rule.code!),
            Variable.withString(rule.id),
          ],
        )
        .getSingleOrNull();
    if (existing != null) {
      throw const PromotionException(PromotionFailure.duplicateCode);
    }
  }

  @override
  Future<void> create(
    PromotionRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.managePromotionsAndTaxes);
    await _db.transaction(() async {
      _access.require(AccessAction.managePromotionsAndTaxes);
      await requireCurrencyEpoch(_db, _currencyEpoch);
      await _validateTarget(rule);
      await _assertCodeAvailable(rule);
      await _db
          .into(_db.discountRules)
          .insert(
            DiscountRulesCompanion.insert(
              id: rule.id,
              name: rule.name,
              couponCode: Value(rule.code),
              scope: rule.scope.name,
              targetId: Value(rule.targetId),
              kind: rule.kind.name,
              value: rule.value,
              currencyCode: rule.currency.code,
              currencyFractionDigits: rule.currency.fractionDigits,
              minimumSubtotalMinor: rule.minimumSubtotalMinor,
              startsAt: Value(rule.startsAtUtcMs),
              endsAt: Value(rule.endsAtUtcMs),
              isActive: Value(rule.active),
              deviceId: deviceId,
              createdAt: timestampUtcMs,
              updatedAt: timestampUtcMs,
              rowVersion: 1,
            ),
          );
    });
  }

  @override
  Future<void> update(
    PromotionRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.managePromotionsAndTaxes);
    await _db.transaction(() async {
      _access.require(AccessAction.managePromotionsAndTaxes);
      await requireCurrencyEpoch(_db, _currencyEpoch);
      await _validateTarget(rule);
      await _assertCodeAvailable(rule);
      final written =
          await (_db.update(_db.discountRules)..where(
                (row) =>
                    row.id.equals(rule.id) &
                    row.rowVersion.equals(rule.rowVersion) &
                    row.deletedAt.isNull(),
              ))
              .write(
                _fields(
                  rule,
                  deviceId,
                  timestampUtcMs,
                  nextVersion: rule.rowVersion + 1,
                ),
              );
      if (written != 1) {
        throw const PromotionException(PromotionFailure.staleRecord);
      }
    });
  }

  @override
  Future<void> archive(
    PromotionRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  }) => _db.transaction(() async {
    _access.require(AccessAction.managePromotionsAndTaxes);
    await requireCurrencyEpoch(_db, _currencyEpoch);
    final written =
        await (_db.update(_db.discountRules)..where(
              (row) =>
                  row.id.equals(rule.id) &
                  row.rowVersion.equals(rule.rowVersion) &
                  row.deletedAt.isNull(),
            ))
            .write(
              DiscountRulesCompanion(
                deletedAt: Value(timestampUtcMs),
                updatedAt: Value(timestampUtcMs),
                deviceId: Value(deviceId),
                rowVersion: Value(rule.rowVersion + 1),
              ),
            );
    if (written != 1) {
      throw const PromotionException(PromotionFailure.staleRecord);
    }
  });
}
