import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../domain/tax_repository.dart';
import '../domain/tax_rule.dart';

/// Draft settings are versioned and soft-deleted, never used to collect taxes.
final class DriftTaxRepository implements TaxRepository {
  const DriftTaxRepository(this._db, {required this._access});
  final CommercialAccess _access;
  final AppDatabase _db;

  TaxRule _map(TaxRuleRecord row) => TaxRule(
    id: row.id,
    name: row.name,
    scope: TaxScope.values.byName(row.scope),
    mode: TaxMode.values.byName(row.mode),
    targetId: row.targetId,
    rateBasisPoints: row.rateBasisPoints,
    active: row.isActive,
    rowVersion: row.rowVersion,
  );

  /// A fresh database read for transactional checkout, not a stream cache.
  Future<List<TaxRule>> readRules() async {
    _access.require(AccessAction.sell);
    final rows = await (_db.select(
      _db.taxRuleRecords,
    )..where((row) => row.deletedAt.isNull())).get();
    return List.unmodifiable(rows.map(_map));
  }

  @override
  Stream<List<TaxRule>> watchRules() {
    _access.require(AccessAction.sell);
    return (_db.select(_db.taxRuleRecords)
          ..where((row) => row.deletedAt.isNull())
          ..orderBy([(row) => OrderingTerm.asc(row.name)]))
        .watch()
        .map((rows) => List<TaxRule>.unmodifiable(rows.map(_map)));
  }

  void _validateRule(TaxRule rule) {
    if (rule.rowVersion < 1) {
      throw const TaxException(TaxFailure.staleRecord);
    }
    validateTax(
      TaxInput(
        name: rule.name,
        scope: rule.scope,
        targetId: rule.targetId,
        mode: rule.mode,
        rateBasisPoints: rule.rateBasisPoints,
        active: rule.active,
      ),
      id: rule.id,
      rowVersion: rule.rowVersion,
    );
  }

  Future<void> _validateTarget(TaxRule rule) async {
    if (rule.scope == TaxScope.order) {
      return;
    }
    if (rule.scope == TaxScope.category) {
      final category =
          await (_db.select(_db.catalogCategories)..where(
                (row) => row.id.equals(rule.targetId!) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (category == null) {
        throw const TaxException(TaxFailure.invalidTarget);
      }
    } else {
      final product =
          await (_db.select(_db.catalogProducts)..where(
                (row) => row.id.equals(rule.targetId!) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (product == null) {
        throw const TaxException(TaxFailure.invalidTarget);
      }
    }
  }

  @override
  Future<void> create(
    TaxRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.managePromotionsAndTaxes);
    _validateRule(rule);
    await _db.transaction(() async {
      _access.require(AccessAction.managePromotionsAndTaxes);
      await _validateTarget(rule);
      await _db
          .into(_db.taxRuleRecords)
          .insert(
            TaxRuleRecordsCompanion.insert(
              id: rule.id,
              name: rule.name,
              scope: rule.scope.name,
              targetId: Value(rule.targetId),
              mode: rule.mode.name,
              rateBasisPoints: rule.rateBasisPoints,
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
    TaxRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  }) async {
    _access.require(AccessAction.managePromotionsAndTaxes);
    _validateRule(rule);
    await _db.transaction(() async {
      _access.require(AccessAction.managePromotionsAndTaxes);
      await _validateTarget(rule);
      final written =
          await (_db.update(_db.taxRuleRecords)..where(
                (row) =>
                    row.id.equals(rule.id) &
                    row.rowVersion.equals(rule.rowVersion) &
                    row.deletedAt.isNull(),
              ))
              .write(
                TaxRuleRecordsCompanion(
                  name: Value(rule.name),
                  scope: Value(rule.scope.name),
                  targetId: Value(rule.targetId),
                  mode: Value(rule.mode.name),
                  rateBasisPoints: Value(rule.rateBasisPoints),
                  isActive: Value(rule.active),
                  deviceId: Value(deviceId),
                  updatedAt: Value(timestampUtcMs),
                  rowVersion: Value(rule.rowVersion + 1),
                ),
              );
      if (written != 1) {
        throw const TaxException(TaxFailure.staleRecord);
      }
    });
  }

  @override
  Future<void> archive(
    TaxRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  }) => _db.transaction(() async {
    _access.require(AccessAction.managePromotionsAndTaxes);
    _validateRule(rule);
    final written =
        await (_db.update(_db.taxRuleRecords)..where(
              (row) =>
                  row.id.equals(rule.id) &
                  row.rowVersion.equals(rule.rowVersion) &
                  row.deletedAt.isNull(),
            ))
            .write(
              TaxRuleRecordsCompanion(
                deletedAt: Value(timestampUtcMs),
                deviceId: Value(deviceId),
                updatedAt: Value(timestampUtcMs),
                rowVersion: Value(rule.rowVersion + 1),
              ),
            );
    if (written != 1) {
      throw const TaxException(TaxFailure.staleRecord);
    }
  });
}
