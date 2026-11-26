import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../domain/store_configuration.dart';
import '../domain/store_configuration_repository.dart';

final class DriftStoreConfigurationRepository
    implements StoreConfigurationRepository {
  const DriftStoreConfigurationRepository(
    this._database, {
    required this._access,
  });
  final CommercialAccess _access;

  static const _primarySlot = 'primary';
  final AppDatabase _database;

  @override
  Future<StoreConfiguration?> load() => _database.transaction(() async {
    final row =
        await (_database.select(_database.storeProfiles)..where(
              (table) =>
                  table.slot.equals(_primarySlot) & table.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    return StoreConfiguration(
      id: row.id,
      businessName: row.businessName,
      countryPackId: row.countryPackId,
      countryPackVersion: row.countryPackVersion,
      currencyCode: row.currencyCode,
      locale: row.locale,
      deviceId: row.deviceId,
      createdAtUtcMs: row.createdAt,
      updatedAtUtcMs: row.updatedAt,
      rowVersion: row.rowVersion,
      currencyEpoch: await readCurrencyEpoch(_database),
    );
  });

  @override
  Future<void> create(StoreConfiguration configuration) async {
    _access.require(AccessAction.manageStoreSettings);
    await _database.transaction(() async {
      _access.require(AccessAction.manageStoreSettings);
      final existing = await (_database.select(
        _database.storeProfiles,
      )..where((table) => table.slot.equals(_primarySlot))).getSingleOrNull();
      if (existing != null) {
        throw StateError('Local store is already initialized');
      }
      await _database
          .into(_database.storeProfiles)
          .insert(
            StoreProfilesCompanion.insert(
              id: configuration.id,
              slot: _primarySlot,
              businessName: configuration.businessName,
              countryPackId: configuration.countryPackId,
              countryPackVersion: configuration.countryPackVersion,
              currencyCode: configuration.currencyCode,
              locale: configuration.locale,
              deviceId: configuration.deviceId,
              createdAt: configuration.createdAtUtcMs,
              updatedAt: configuration.updatedAtUtcMs,
              rowVersion: configuration.rowVersion,
            ),
          );
    });
  }
}
