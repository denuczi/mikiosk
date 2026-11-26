import 'dart:math' as math;
import 'dart:typed_data' as typed;

import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/clock.dart';
import '../domain/store_profile.dart';

final class DriftStoreProfileRepository implements StoreProfileRepository {
  const DriftStoreProfileRepository(
    this._database,
    this._clock, {
    required this._access,
  });
  final CommercialAccess _access;

  final AppDatabase _database;
  final Clock _clock;

  static const _columns = {
    StoreProfileField.legalName: 'legal_name',
    StoreProfileField.taxId: 'tax_id',
    StoreProfileField.phone: 'phone',
    StoreProfileField.email: 'email',
    StoreProfileField.website: 'website',
    StoreProfileField.address: 'address',
    StoreProfileField.city: 'city',
    StoreProfileField.region: 'region',
    StoreProfileField.postalCode: 'postal_code',
    StoreProfileField.country: 'country',
    StoreProfileField.receiptFooter: 'receipt_footer',
  };

  @override
  Future<StoreBusinessProfile> load() async {
    _access.require(AccessAction.printReceipt);
    final row = await _database.customSelect('''
SELECT s.id, s.business_name, s.row_version, s.currency_code, d.*
FROM store_profiles s LEFT JOIN store_profile_details d ON d.store_id = s.id
WHERE s.slot = 'primary' AND s.deleted_at IS NULL
''').getSingleOrNull();
    if (row == null) throw StateError('Local store is not initialized');
    return StoreBusinessProfile(
      storeId: row.read<String>('id'),
      rowVersion: row.read<int>('row_version'),
      currencyCode: row.read<String>('currency_code'),
      details: StoreProfileInput({
        StoreProfileField.businessName: row.read<String>('business_name'),
        for (final column in _columns.entries)
          column.key: row.readNullable<String>(column.value) ?? '',
      }, logo: row.readNullable<typed.Uint8List>('logo_png')),
    );
  }

  @override
  Future<StoreBusinessProfile> save(
    StoreBusinessProfile original,
    StoreProfileInput input,
  ) => _database.transaction(() async {
    _access.require(AccessAction.manageStoreSettings);
    final table = _database.storeProfiles;
    final current =
        await (_database.select(table)..where(
              (row) =>
                  row.id.equals(original.storeId) &
                  row.slot.equals('primary') &
                  row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (current == null || current.rowVersion != original.rowVersion) {
      throw const StoreProfileConflict();
    }
    final changed =
        await (_database.update(table)..where(
              (row) =>
                  row.id.equals(original.storeId) &
                  row.rowVersion.equals(original.rowVersion) &
                  row.deletedAt.isNull(),
            ))
            .write(
              StoreProfilesCompanion(
                businessName: Value(input[StoreProfileField.businessName]),
                updatedAt: Value(
                  math.max(
                    current.updatedAt,
                    _clock.nowUtc().millisecondsSinceEpoch,
                  ),
                ),
                rowVersion: Value(current.rowVersion + 1),
              ),
            );
    if (changed != 1) throw const StoreProfileConflict();
    // Column identifiers are a fixed internal whitelist; values are bound.
    final columns = _columns.values.join(', ');
    final placeholders = List.filled(_columns.length + 2, '?').join(', ');
    final assignments = _columns.values
        .map((c) => '$c = excluded.$c')
        .join(', ');
    await _database.customStatement(
      'INSERT INTO store_profile_details (store_id, $columns, logo_png) '
      'VALUES ($placeholders) ON CONFLICT(store_id) DO UPDATE SET '
      '$assignments, logo_png = excluded.logo_png',
      [
        original.storeId,
        for (final field in _columns.keys) input[field],
        input.logo,
      ],
    );
    return load();
  });
}
