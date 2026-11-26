import 'dart:convert';
import 'dart:math' as math;

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/money.dart';
import '../../regional/domain/country_pack.dart';
import '../../regional/domain/country_pack_catalog.dart';
import '../domain/store_currency_change.dart';

final class DriftStoreCurrencyChangeRepository
    implements StoreCurrencyChangeRepository {
  const DriftStoreCurrencyChangeRepository(
    this._db,
    this._catalog,
    this._clock, {
    required this._access,
  });
  final CommercialAccess _access;
  final AppDatabase _db;
  final CountryPackCatalog _catalog;
  final Clock _clock;
  static const _batchSize = 128;

  @override
  Future<CurrencyChangePreview> preview(
    CountryPack target,
    CurrencyConversionRate rate,
  ) async {
    _access.require(AccessAction.manageStoreSettings);
    return _db.transaction(() async {
      _access.require(AccessAction.manageStoreSettings);
      return (await _plan(target, rate)).preview;
    });
  }

  Future<_ChangePlan> _plan(
    CountryPack target,
    CurrencyConversionRate rate,
  ) async {
    final store =
        await (_db.select(_db.storeProfiles)
              ..where((t) => t.slot.equals('primary') & t.deletedAt.isNull()))
            .getSingle();
    final source = _catalog
        .resolve(
          store.countryPackId,
          store.countryPackVersion,
          store.currencyCode,
        )
        .currency;
    final destination = _catalog.resolve(
      target.id,
      target.version,
      target.currency.code,
    );
    if (source.code == destination.currency.code) {
      throw const CurrencyChangeException(CurrencyChangeFailure.stale);
    }
    if (await _exists(
          "SELECT 1 FROM checkout_attempt_records WHERE state='open' UNION ALL SELECT 1 FROM sale_return_attempts WHERE state='open' LIMIT 1",
        ) ||
        await _exists(
          'SELECT 1 FROM catalog_products WHERE reserved_steps != 0 LIMIT 1',
        )) {
      throw const CurrencyChangeException(
        CurrencyChangeFailure.pendingCheckout,
      );
    }
    if (await _exists(
      "SELECT 1 FROM cash_sessions WHERE closed_at IS NULL LIMIT 1",
    )) {
      throw const CurrencyChangeException(
        CurrencyChangeFailure.openCashSession,
      );
    }
    final drafts = await (_db.select(_db.savedDraftRecords)..limit(2)).get();
    if (drafts.length > 1) {
      throw const CurrencyChangeException(CurrencyChangeFailure.drafts);
    }
    for (final draft in drafts) {
      try {
        final payload = jsonDecode(draft.payload) as Map<String, dynamic>;
        if (draft.storeId != store.id ||
            draft.state != 'active' ||
            draft.couponCode != null ||
            payload.length != 5 ||
            payload['schema'] is! int ||
            payload['schema'] != 1 ||
            payload['currency'] != source.code ||
            payload['fractionDigits'] is! int ||
            payload['fractionDigits'] != source.fractionDigits ||
            payload['orderDiscount'] is! int ||
            payload['orderDiscount'] != 0 ||
            (payload['lines'] as List<dynamic>).isNotEmpty) {
          throw const FormatException('Draft is not empty');
        }
      } on Object {
        throw const CurrencyChangeException(CurrencyChangeFailure.drafts);
      }
    }
    if (await _exists(
      'SELECT 1 FROM customer_records WHERE balance_minor != 0 LIMIT 1',
    )) {
      throw const CurrencyChangeException(CurrencyChangeFailure.debt);
    }
    if (await _db
            .customSelect(
              'SELECT 1 FROM customer_records WHERE store_id != ? OR currency_code != ? OR fraction_digits != ? LIMIT 1',
              variables: [
                Variable.withString(store.id),
                Variable.withString(source.code),
                Variable.withInt(source.fractionDigits),
              ],
            )
            .getSingleOrNull() !=
        null) {
      throw const CurrencyChangeException(CurrencyChangeFailure.invalidAmounts);
    }
    final customers =
        (await _db
                .customSelect('SELECT COUNT(*) AS total FROM customer_records')
                .getSingle())
            .read<int>('total');
    final revision =
        (await _db
                .customSelect(
                  'SELECT revision FROM currency_plan_revision WHERE slot=1',
                )
                .getSingle())
            .read<int>('revision');
    final scan = await _scan(source, destination.currency, rate);
    return _ChangePlan(
      store,
      drafts,
      CurrencyChangePreview(
        source: source,
        target: destination,
        rate: rate,
        products: scan.products,
        promotions: scan.promotions,
        customers: customers,
        samples: scan.samples,
        zeroAmounts: scan.zeroAmounts,
        revision: jsonEncode([
          store.id,
          revision,
          destination.id,
          destination.version,
          rate.decimal,
          rate.nominal,
        ]),
      ),
    );
  }

  /// Bounded keyset traversal. Validation and execution share exactly the same
  /// arithmetic and policy; all writes remain in the caller's transaction.
  Future<
    ({
      int products,
      int promotions,
      int zeroAmounts,
      List<CurrencyChangeSample> samples,
    })
  >
  _scan(
    Currency source,
    Currency destination,
    CurrencyConversionRate rate, {
    StoreProfile? store,
    int? now,
    int? changeId,
  }) async {
    final samples = <CurrencyChangeSample>[];
    var products = 0;
    var promotions = 0;
    final zeroBlockers =
        <CurrencyChangeFailure, ({int count, List<String> names})>{};
    var zeroAmounts = 0;
    int convert(
      int amount, {
      CurrencyChangeFailure? zeroFailure,
      String? name,
    }) {
      final result = rate
          .convert(Money(amount, source), destination)
          .minorUnits;
      if (amount > 0 && result == 0) {
        if (zeroFailure != null) {
          // A write pass must never persist a blocked amount, even if called
          // without the preceding validation pass by a future maintainer.
          if (store != null) {
            throw CurrencyChangeException(zeroFailure, recordName: name);
          }
          final previous = zeroBlockers[zeroFailure];
          final names = previous?.names ?? <String>[];
          if (name != null && names.length < 8) {
            names.add(name);
          }
          zeroBlockers[zeroFailure] = (
            count: (previous?.count ?? 0) + 1,
            names: names,
          );
        }
        zeroAmounts++;
      }
      return result;
    }

    try {
      String? cursor;
      while (true) {
        final rows =
            await (_db.select(_db.catalogProducts)
                  ..where(
                    (t) => cursor == null
                        ? const Constant<bool>(true)
                        : t.id.isBiggerThanValue(cursor),
                  )
                  ..orderBy([(t) => OrderingTerm.asc(t.id)])
                  ..limit(_batchSize))
                .get();
        if (rows.isEmpty) {
          break;
        }
        final changes = <({CatalogProduct row, int price, int? cost})>[];
        for (final p in rows) {
          if (p.currencyCode != source.code ||
              p.currencyFractionDigits != source.fractionDigits) {
            throw const FormatException('Unexpected product currency');
          }
          final price = convert(
            p.priceMinor,
            zeroFailure: CurrencyChangeFailure.zeroPrice,
            name: p.name,
          );
          final cost = p.costMinor == null
              ? null
              : convert(
                  p.costMinor!,
                  zeroFailure: CurrencyChangeFailure.zeroCost,
                  name: p.name,
                );
          products++;
          if (samples.length < 8 && p.deletedAt == null) {
            samples.add((
              name: p.name,
              before: Money(p.priceMinor, source),
              after: Money(price, destination),
              costBefore: p.costMinor == null
                  ? null
                  : Money(p.costMinor!, source),
              costAfter: cost == null ? null : Money(cost, destination),
            ));
          }
          if (store != null) {
            changes.add((row: p, price: price, cost: cost));
          }
        }
        if (store != null) {
          final device = store.deviceId;
          final timestamp = now!;
          await _db.batch((batch) {
            for (final p in changes) {
              batch.update(
                _db.catalogProducts,
                CatalogProductsCompanion(
                  priceMinor: Value(p.price),
                  costMinor: Value(p.cost),
                  currencyCode: Value(destination.code),
                  currencyFractionDigits: Value(destination.fractionDigits),
                  rowVersion: Value(p.row.rowVersion + 1),
                  updatedAt: Value(math.max(timestamp, p.row.updatedAt)),
                  deviceId: Value(device),
                ),
                where: (t) => t.id.equals(p.row.id),
              );
            }
          });
        }
        cursor = rows.last.id;
      }
      cursor = null;
      while (true) {
        final rows =
            await (_db.select(_db.discountRules)
                  ..where(
                    (t) =>
                        t.deletedAt.isNull() &
                        (cursor == null
                            ? const Constant<bool>(true)
                            : t.id.isBiggerThanValue(cursor)),
                  )
                  ..orderBy([(t) => OrderingTerm.asc(t.id)])
                  ..limit(_batchSize))
                .get();
        if (rows.isEmpty) {
          break;
        }
        final changes = <({DiscountRule row, int value, int minimum})>[];
        for (final p in rows) {
          if (p.currencyCode != source.code ||
              p.currencyFractionDigits != source.fractionDigits ||
              (p.kind != 'fixed' && p.kind != 'percentage')) {
            throw const FormatException('Unexpected promotion currency');
          }
          final value = p.kind == 'fixed'
              ? convert(
                  p.value,
                  zeroFailure: CurrencyChangeFailure.zeroDiscount,
                  name: p.name,
                )
              : p.value;
          if (p.value <= 0 || (p.kind == 'percentage' && p.value > 10000)) {
            throw const FormatException('Invalid source discount');
          }
          final minimum = convert(
            p.minimumSubtotalMinor,
            zeroFailure: CurrencyChangeFailure.zeroMinimum,
            name: p.name,
          );
          promotions++;
          if (store != null) {
            changes.add((row: p, value: value, minimum: minimum));
          }
        }
        if (store != null) {
          final device = store.deviceId;
          final timestamp = now!;
          await _db.batch((batch) {
            for (final p in changes) {
              batch.customStatement(
                'INSERT INTO currency_promotion_changes (change_id,promotion_id,kind,before_value,after_value,before_minimum,after_minimum) VALUES (?,?,?,?,?,?,?)',
                [
                  changeId!,
                  p.row.id,
                  p.row.kind,
                  p.row.value,
                  p.value,
                  p.row.minimumSubtotalMinor,
                  p.minimum,
                ],
              );
              batch.update(
                _db.discountRules,
                DiscountRulesCompanion(
                  value: Value(p.value),
                  minimumSubtotalMinor: Value(p.minimum),
                  currencyCode: Value(destination.code),
                  currencyFractionDigits: Value(destination.fractionDigits),
                  rowVersion: Value(p.row.rowVersion + 1),
                  updatedAt: Value(math.max(timestamp, p.row.updatedAt)),
                  deviceId: Value(device),
                ),
                where: (t) => t.id.equals(p.row.id),
              );
            }
          });
        }
        cursor = rows.last.id;
      }
    } on FormatException {
      throw const CurrencyChangeException(CurrencyChangeFailure.invalidAmounts);
    }
    if (zeroBlockers.isNotEmpty) {
      final blocker = zeroBlockers.entries.first;
      throw CurrencyChangeException(
        blocker.key,
        recordName: blocker.value.names.firstOrNull,
        affectedCount: blocker.value.count,
        sampleNames: List.unmodifiable(blocker.value.names),
      );
    }
    return (
      products: products,
      promotions: promotions,
      zeroAmounts: zeroAmounts,
      samples: List<CurrencyChangeSample>.unmodifiable(samples),
    );
  }

  Future<bool> _exists(String sql) async =>
      await _db.customSelect(sql).getSingleOrNull() != null;

  @override
  Future<void> apply(CurrencyChangePreview expected) =>
      _db.transaction(() async {
        _access.require(AccessAction.manageStoreSettings);
        final plan = await _plan(expected.target, expected.rate);
        final preview = plan.preview;
        if (preview.revision != expected.revision) {
          throw const CurrencyChangeException(CurrencyChangeFailure.stale);
        }
        final store = plan.store;
        final target = preview.target;
        final now = math.max(
          store.updatedAt,
          _clock.nowUtc().millisecondsSinceEpoch,
        );
        for (final draft in plan.drafts) {
          await (_db.delete(
            _db.savedDraftRecords,
          )..where((t) => t.id.equals(draft.id))).go();
        }
        await _db.customStatement(
          '''
INSERT INTO store_currency_changes (store_id,source_code,source_digits,target_code,target_digits,rate,products,promotions,customers,recorded_at,device_id)
VALUES (?,?,?,?,?,?,?,?,?,?,?)
''',
          [
            store.id,
            preview.source.code,
            preview.source.fractionDigits,
            target.currency.code,
            target.currency.fractionDigits,
            preview.rate.decimal,
            preview.products,
            preview.promotions,
            preview.customers,
            now,
            store.deviceId,
          ],
        );
        final changeId = await readCurrencyEpoch(_db);
        await _db.customStatement(
          'INSERT INTO currency_change_details VALUES (?,?,?)',
          [
            changeId,
            preview.rate.nominal ? 'nominal' : 'manual',
            preview.zeroAmounts,
          ],
        );
        final changed =
            await (_db.update(_db.storeProfiles)..where(
                  (t) =>
                      t.id.equals(store.id) &
                      t.rowVersion.equals(store.rowVersion),
                ))
                .write(
                  StoreProfilesCompanion(
                    countryPackId: Value(target.id),
                    countryPackVersion: Value(target.version),
                    currencyCode: Value(target.currency.code),
                    locale: Value(target.locale),
                    updatedAt: Value(now),
                    rowVersion: Value(store.rowVersion + 1),
                  ),
                );
        if (changed != 1) {
          throw const CurrencyChangeException(CurrencyChangeFailure.stale);
        }
        await _scan(
          preview.source,
          target.currency,
          preview.rate,
          store: store,
          now: now,
          changeId: changeId,
        );
        await _db.customUpdate(
          '''
UPDATE customer_records SET currency_code=?, fraction_digits=?, row_version=row_version+1, updated_at=MAX(updated_at,?) WHERE store_id=?
''',
          variables: [
            Variable.withString(target.currency.code),
            Variable.withInt(target.currency.fractionDigits),
            Variable.withInt(now),
            Variable.withString(store.id),
          ],
          updates: {_db.customerRecords},
        );
      });
}

final class _ChangePlan {
  const _ChangePlan(this.store, this.drafts, this.preview);
  final StoreProfile store;
  final List<SavedDraftRecord> drafts;
  final CurrencyChangePreview preview;
}
