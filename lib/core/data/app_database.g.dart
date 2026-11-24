// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $StoreProfilesTable extends StoreProfiles
    with TableInfo<$StoreProfilesTable, StoreProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoreProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _slotMeta = const VerificationMeta('slot');
  @override
  late final GeneratedColumn<String> slot = GeneratedColumn<String>(
    'slot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _businessNameMeta = const VerificationMeta(
    'businessName',
  );
  @override
  late final GeneratedColumn<String> businessName = GeneratedColumn<String>(
    'business_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryPackIdMeta = const VerificationMeta(
    'countryPackId',
  );
  @override
  late final GeneratedColumn<String> countryPackId = GeneratedColumn<String>(
    'country_pack_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryPackVersionMeta =
      const VerificationMeta('countryPackVersion');
  @override
  late final GeneratedColumn<int> countryPackVersion = GeneratedColumn<int>(
    'country_pack_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    slot,
    businessName,
    countryPackId,
    countryPackVersion,
    currencyCode,
    locale,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'store_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoreProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('slot')) {
      context.handle(
        _slotMeta,
        slot.isAcceptableOrUnknown(data['slot']!, _slotMeta),
      );
    } else if (isInserting) {
      context.missing(_slotMeta);
    }
    if (data.containsKey('business_name')) {
      context.handle(
        _businessNameMeta,
        businessName.isAcceptableOrUnknown(
          data['business_name']!,
          _businessNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_businessNameMeta);
    }
    if (data.containsKey('country_pack_id')) {
      context.handle(
        _countryPackIdMeta,
        countryPackId.isAcceptableOrUnknown(
          data['country_pack_id']!,
          _countryPackIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countryPackIdMeta);
    }
    if (data.containsKey('country_pack_version')) {
      context.handle(
        _countryPackVersionMeta,
        countryPackVersion.isAcceptableOrUnknown(
          data['country_pack_version']!,
          _countryPackVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countryPackVersionMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoreProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoreProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      slot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}slot'],
      )!,
      businessName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}business_name'],
      )!,
      countryPackId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_pack_id'],
      )!,
      countryPackVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}country_pack_version'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $StoreProfilesTable createAlias(String alias) {
    return $StoreProfilesTable(attachedDatabase, alias);
  }
}

class StoreProfile extends DataClass implements Insertable<StoreProfile> {
  final String id;
  final String slot;
  final String businessName;
  final String countryPackId;
  final int countryPackVersion;
  final String currencyCode;
  final String locale;
  final String deviceId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int rowVersion;
  const StoreProfile({
    required this.id,
    required this.slot,
    required this.businessName,
    required this.countryPackId,
    required this.countryPackVersion,
    required this.currencyCode,
    required this.locale,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['slot'] = Variable<String>(slot);
    map['business_name'] = Variable<String>(businessName);
    map['country_pack_id'] = Variable<String>(countryPackId);
    map['country_pack_version'] = Variable<int>(countryPackVersion);
    map['currency_code'] = Variable<String>(currencyCode);
    map['locale'] = Variable<String>(locale);
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  StoreProfilesCompanion toCompanion(bool nullToAbsent) {
    return StoreProfilesCompanion(
      id: Value(id),
      slot: Value(slot),
      businessName: Value(businessName),
      countryPackId: Value(countryPackId),
      countryPackVersion: Value(countryPackVersion),
      currencyCode: Value(currencyCode),
      locale: Value(locale),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory StoreProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoreProfile(
      id: serializer.fromJson<String>(json['id']),
      slot: serializer.fromJson<String>(json['slot']),
      businessName: serializer.fromJson<String>(json['businessName']),
      countryPackId: serializer.fromJson<String>(json['countryPackId']),
      countryPackVersion: serializer.fromJson<int>(json['countryPackVersion']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      locale: serializer.fromJson<String>(json['locale']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'slot': serializer.toJson<String>(slot),
      'businessName': serializer.toJson<String>(businessName),
      'countryPackId': serializer.toJson<String>(countryPackId),
      'countryPackVersion': serializer.toJson<int>(countryPackVersion),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'locale': serializer.toJson<String>(locale),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  StoreProfile copyWith({
    String? id,
    String? slot,
    String? businessName,
    String? countryPackId,
    int? countryPackVersion,
    String? currencyCode,
    String? locale,
    String? deviceId,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? rowVersion,
  }) => StoreProfile(
    id: id ?? this.id,
    slot: slot ?? this.slot,
    businessName: businessName ?? this.businessName,
    countryPackId: countryPackId ?? this.countryPackId,
    countryPackVersion: countryPackVersion ?? this.countryPackVersion,
    currencyCode: currencyCode ?? this.currencyCode,
    locale: locale ?? this.locale,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  StoreProfile copyWithCompanion(StoreProfilesCompanion data) {
    return StoreProfile(
      id: data.id.present ? data.id.value : this.id,
      slot: data.slot.present ? data.slot.value : this.slot,
      businessName: data.businessName.present
          ? data.businessName.value
          : this.businessName,
      countryPackId: data.countryPackId.present
          ? data.countryPackId.value
          : this.countryPackId,
      countryPackVersion: data.countryPackVersion.present
          ? data.countryPackVersion.value
          : this.countryPackVersion,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      locale: data.locale.present ? data.locale.value : this.locale,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoreProfile(')
          ..write('id: $id, ')
          ..write('slot: $slot, ')
          ..write('businessName: $businessName, ')
          ..write('countryPackId: $countryPackId, ')
          ..write('countryPackVersion: $countryPackVersion, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('locale: $locale, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    slot,
    businessName,
    countryPackId,
    countryPackVersion,
    currencyCode,
    locale,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoreProfile &&
          other.id == this.id &&
          other.slot == this.slot &&
          other.businessName == this.businessName &&
          other.countryPackId == this.countryPackId &&
          other.countryPackVersion == this.countryPackVersion &&
          other.currencyCode == this.currencyCode &&
          other.locale == this.locale &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.rowVersion == this.rowVersion);
}

class StoreProfilesCompanion extends UpdateCompanion<StoreProfile> {
  final Value<String> id;
  final Value<String> slot;
  final Value<String> businessName;
  final Value<String> countryPackId;
  final Value<int> countryPackVersion;
  final Value<String> currencyCode;
  final Value<String> locale;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const StoreProfilesCompanion({
    this.id = const Value.absent(),
    this.slot = const Value.absent(),
    this.businessName = const Value.absent(),
    this.countryPackId = const Value.absent(),
    this.countryPackVersion = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.locale = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StoreProfilesCompanion.insert({
    required String id,
    required String slot,
    required String businessName,
    required String countryPackId,
    required int countryPackVersion,
    required String currencyCode,
    required String locale,
    required String deviceId,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       slot = Value(slot),
       businessName = Value(businessName),
       countryPackId = Value(countryPackId),
       countryPackVersion = Value(countryPackVersion),
       currencyCode = Value(currencyCode),
       locale = Value(locale),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<StoreProfile> custom({
    Expression<String>? id,
    Expression<String>? slot,
    Expression<String>? businessName,
    Expression<String>? countryPackId,
    Expression<int>? countryPackVersion,
    Expression<String>? currencyCode,
    Expression<String>? locale,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (slot != null) 'slot': slot,
      if (businessName != null) 'business_name': businessName,
      if (countryPackId != null) 'country_pack_id': countryPackId,
      if (countryPackVersion != null)
        'country_pack_version': countryPackVersion,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (locale != null) 'locale': locale,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StoreProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? slot,
    Value<String>? businessName,
    Value<String>? countryPackId,
    Value<int>? countryPackVersion,
    Value<String>? currencyCode,
    Value<String>? locale,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return StoreProfilesCompanion(
      id: id ?? this.id,
      slot: slot ?? this.slot,
      businessName: businessName ?? this.businessName,
      countryPackId: countryPackId ?? this.countryPackId,
      countryPackVersion: countryPackVersion ?? this.countryPackVersion,
      currencyCode: currencyCode ?? this.currencyCode,
      locale: locale ?? this.locale,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (slot.present) {
      map['slot'] = Variable<String>(slot.value);
    }
    if (businessName.present) {
      map['business_name'] = Variable<String>(businessName.value);
    }
    if (countryPackId.present) {
      map['country_pack_id'] = Variable<String>(countryPackId.value);
    }
    if (countryPackVersion.present) {
      map['country_pack_version'] = Variable<int>(countryPackVersion.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoreProfilesCompanion(')
          ..write('id: $id, ')
          ..write('slot: $slot, ')
          ..write('businessName: $businessName, ')
          ..write('countryPackId: $countryPackId, ')
          ..write('countryPackVersion: $countryPackVersion, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('locale: $locale, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogCategoriesTable extends CatalogCategories
    with TableInfo<$CatalogCategoriesTable, CatalogCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $CatalogCategoriesTable createAlias(String alias) {
    return $CatalogCategoriesTable(attachedDatabase, alias);
  }
}

class CatalogCategory extends DataClass implements Insertable<CatalogCategory> {
  final String id;
  final String name;
  final String deviceId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int rowVersion;
  const CatalogCategory({
    required this.id,
    required this.name,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  CatalogCategoriesCompanion toCompanion(bool nullToAbsent) {
    return CatalogCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory CatalogCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogCategory(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  CatalogCategory copyWith({
    String? id,
    String? name,
    String? deviceId,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? rowVersion,
  }) => CatalogCategory(
    id: id ?? this.id,
    name: name ?? this.name,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  CatalogCategory copyWithCompanion(CatalogCategoriesCompanion data) {
    return CatalogCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogCategory(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.rowVersion == this.rowVersion);
}

class CatalogCategoriesCompanion extends UpdateCompanion<CatalogCategory> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const CatalogCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogCategoriesCompanion.insert({
    required String id,
    required String name,
    required String deviceId,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<CatalogCategory> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return CatalogCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogProductsTable extends CatalogProducts
    with TableInfo<$CatalogProductsTable, CatalogProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES catalog_categories (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _priceMinorMeta = const VerificationMeta(
    'priceMinor',
  );
  @override
  late final GeneratedColumn<int> priceMinor = GeneratedColumn<int>(
    'price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _costMinorMeta = const VerificationMeta(
    'costMinor',
  );
  @override
  late final GeneratedColumn<int> costMinor = GeneratedColumn<int>(
    'cost_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stockStepsMeta = const VerificationMeta(
    'stockSteps',
  );
  @override
  late final GeneratedColumn<int> stockSteps = GeneratedColumn<int>(
    'stock_steps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reservedStepsMeta = const VerificationMeta(
    'reservedSteps',
  );
  @override
  late final GeneratedColumn<int> reservedSteps = GeneratedColumn<int>(
    'reserved_steps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitCodeMeta = const VerificationMeta(
    'unitCode',
  );
  @override
  late final GeneratedColumn<String> unitCode = GeneratedColumn<String>(
    'unit_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('each'),
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyFractionDigitsMeta =
      const VerificationMeta('currencyFractionDigits');
  @override
  late final GeneratedColumn<int> currencyFractionDigits = GeneratedColumn<int>(
    'currency_fraction_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    categoryId,
    priceMinor,
    costMinor,
    stockSteps,
    reservedSteps,
    currencyCode,
    unitCode,
    imagePath,
    currencyFractionDigits,
    isActive,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('price_minor')) {
      context.handle(
        _priceMinorMeta,
        priceMinor.isAcceptableOrUnknown(data['price_minor']!, _priceMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_priceMinorMeta);
    }
    if (data.containsKey('cost_minor')) {
      context.handle(
        _costMinorMeta,
        costMinor.isAcceptableOrUnknown(data['cost_minor']!, _costMinorMeta),
      );
    }
    if (data.containsKey('stock_steps')) {
      context.handle(
        _stockStepsMeta,
        stockSteps.isAcceptableOrUnknown(data['stock_steps']!, _stockStepsMeta),
      );
    }
    if (data.containsKey('reserved_steps')) {
      context.handle(
        _reservedStepsMeta,
        reservedSteps.isAcceptableOrUnknown(
          data['reserved_steps']!,
          _reservedStepsMeta,
        ),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('unit_code')) {
      context.handle(
        _unitCodeMeta,
        unitCode.isAcceptableOrUnknown(data['unit_code']!, _unitCodeMeta),
      );
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('currency_fraction_digits')) {
      context.handle(
        _currencyFractionDigitsMeta,
        currencyFractionDigits.isAcceptableOrUnknown(
          data['currency_fraction_digits']!,
          _currencyFractionDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyFractionDigitsMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogProduct(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      priceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_minor'],
      )!,
      costMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cost_minor'],
      ),
      stockSteps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stock_steps'],
      )!,
      reservedSteps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reserved_steps'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      unitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_code'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      currencyFractionDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}currency_fraction_digits'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $CatalogProductsTable createAlias(String alias) {
    return $CatalogProductsTable(attachedDatabase, alias);
  }
}

class CatalogProduct extends DataClass implements Insertable<CatalogProduct> {
  final String id;
  final String name;
  final String? categoryId;
  final int priceMinor;
  final int? costMinor;
  final int stockSteps;
  final int reservedSteps;
  final String currencyCode;
  final String unitCode;

  /// Portable reference to an application-managed image file. Null means the
  /// product has no primary image; archived products keep their reference.
  final String? imagePath;
  final int currencyFractionDigits;
  final bool isActive;
  final String deviceId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int rowVersion;
  const CatalogProduct({
    required this.id,
    required this.name,
    this.categoryId,
    required this.priceMinor,
    this.costMinor,
    required this.stockSteps,
    required this.reservedSteps,
    required this.currencyCode,
    required this.unitCode,
    this.imagePath,
    required this.currencyFractionDigits,
    required this.isActive,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['price_minor'] = Variable<int>(priceMinor);
    if (!nullToAbsent || costMinor != null) {
      map['cost_minor'] = Variable<int>(costMinor);
    }
    map['stock_steps'] = Variable<int>(stockSteps);
    map['reserved_steps'] = Variable<int>(reservedSteps);
    map['currency_code'] = Variable<String>(currencyCode);
    map['unit_code'] = Variable<String>(unitCode);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    map['currency_fraction_digits'] = Variable<int>(currencyFractionDigits);
    map['is_active'] = Variable<bool>(isActive);
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  CatalogProductsCompanion toCompanion(bool nullToAbsent) {
    return CatalogProductsCompanion(
      id: Value(id),
      name: Value(name),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      priceMinor: Value(priceMinor),
      costMinor: costMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(costMinor),
      stockSteps: Value(stockSteps),
      reservedSteps: Value(reservedSteps),
      currencyCode: Value(currencyCode),
      unitCode: Value(unitCode),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      currencyFractionDigits: Value(currencyFractionDigits),
      isActive: Value(isActive),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory CatalogProduct.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogProduct(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      priceMinor: serializer.fromJson<int>(json['priceMinor']),
      costMinor: serializer.fromJson<int?>(json['costMinor']),
      stockSteps: serializer.fromJson<int>(json['stockSteps']),
      reservedSteps: serializer.fromJson<int>(json['reservedSteps']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      unitCode: serializer.fromJson<String>(json['unitCode']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      currencyFractionDigits: serializer.fromJson<int>(
        json['currencyFractionDigits'],
      ),
      isActive: serializer.fromJson<bool>(json['isActive']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String?>(categoryId),
      'priceMinor': serializer.toJson<int>(priceMinor),
      'costMinor': serializer.toJson<int?>(costMinor),
      'stockSteps': serializer.toJson<int>(stockSteps),
      'reservedSteps': serializer.toJson<int>(reservedSteps),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'unitCode': serializer.toJson<String>(unitCode),
      'imagePath': serializer.toJson<String?>(imagePath),
      'currencyFractionDigits': serializer.toJson<int>(currencyFractionDigits),
      'isActive': serializer.toJson<bool>(isActive),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  CatalogProduct copyWith({
    String? id,
    String? name,
    Value<String?> categoryId = const Value.absent(),
    int? priceMinor,
    Value<int?> costMinor = const Value.absent(),
    int? stockSteps,
    int? reservedSteps,
    String? currencyCode,
    String? unitCode,
    Value<String?> imagePath = const Value.absent(),
    int? currencyFractionDigits,
    bool? isActive,
    String? deviceId,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? rowVersion,
  }) => CatalogProduct(
    id: id ?? this.id,
    name: name ?? this.name,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    priceMinor: priceMinor ?? this.priceMinor,
    costMinor: costMinor.present ? costMinor.value : this.costMinor,
    stockSteps: stockSteps ?? this.stockSteps,
    reservedSteps: reservedSteps ?? this.reservedSteps,
    currencyCode: currencyCode ?? this.currencyCode,
    unitCode: unitCode ?? this.unitCode,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    currencyFractionDigits:
        currencyFractionDigits ?? this.currencyFractionDigits,
    isActive: isActive ?? this.isActive,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  CatalogProduct copyWithCompanion(CatalogProductsCompanion data) {
    return CatalogProduct(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      priceMinor: data.priceMinor.present
          ? data.priceMinor.value
          : this.priceMinor,
      costMinor: data.costMinor.present ? data.costMinor.value : this.costMinor,
      stockSteps: data.stockSteps.present
          ? data.stockSteps.value
          : this.stockSteps,
      reservedSteps: data.reservedSteps.present
          ? data.reservedSteps.value
          : this.reservedSteps,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      unitCode: data.unitCode.present ? data.unitCode.value : this.unitCode,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      currencyFractionDigits: data.currencyFractionDigits.present
          ? data.currencyFractionDigits.value
          : this.currencyFractionDigits,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogProduct(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('costMinor: $costMinor, ')
          ..write('stockSteps: $stockSteps, ')
          ..write('reservedSteps: $reservedSteps, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('unitCode: $unitCode, ')
          ..write('imagePath: $imagePath, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('isActive: $isActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    categoryId,
    priceMinor,
    costMinor,
    stockSteps,
    reservedSteps,
    currencyCode,
    unitCode,
    imagePath,
    currencyFractionDigits,
    isActive,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogProduct &&
          other.id == this.id &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.priceMinor == this.priceMinor &&
          other.costMinor == this.costMinor &&
          other.stockSteps == this.stockSteps &&
          other.reservedSteps == this.reservedSteps &&
          other.currencyCode == this.currencyCode &&
          other.unitCode == this.unitCode &&
          other.imagePath == this.imagePath &&
          other.currencyFractionDigits == this.currencyFractionDigits &&
          other.isActive == this.isActive &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.rowVersion == this.rowVersion);
}

class CatalogProductsCompanion extends UpdateCompanion<CatalogProduct> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> categoryId;
  final Value<int> priceMinor;
  final Value<int?> costMinor;
  final Value<int> stockSteps;
  final Value<int> reservedSteps;
  final Value<String> currencyCode;
  final Value<String> unitCode;
  final Value<String?> imagePath;
  final Value<int> currencyFractionDigits;
  final Value<bool> isActive;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const CatalogProductsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.priceMinor = const Value.absent(),
    this.costMinor = const Value.absent(),
    this.stockSteps = const Value.absent(),
    this.reservedSteps = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.unitCode = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.currencyFractionDigits = const Value.absent(),
    this.isActive = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogProductsCompanion.insert({
    required String id,
    required String name,
    this.categoryId = const Value.absent(),
    required int priceMinor,
    this.costMinor = const Value.absent(),
    this.stockSteps = const Value.absent(),
    this.reservedSteps = const Value.absent(),
    required String currencyCode,
    this.unitCode = const Value.absent(),
    this.imagePath = const Value.absent(),
    required int currencyFractionDigits,
    this.isActive = const Value.absent(),
    required String deviceId,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       priceMinor = Value(priceMinor),
       currencyCode = Value(currencyCode),
       currencyFractionDigits = Value(currencyFractionDigits),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<CatalogProduct> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<int>? priceMinor,
    Expression<int>? costMinor,
    Expression<int>? stockSteps,
    Expression<int>? reservedSteps,
    Expression<String>? currencyCode,
    Expression<String>? unitCode,
    Expression<String>? imagePath,
    Expression<int>? currencyFractionDigits,
    Expression<bool>? isActive,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (priceMinor != null) 'price_minor': priceMinor,
      if (costMinor != null) 'cost_minor': costMinor,
      if (stockSteps != null) 'stock_steps': stockSteps,
      if (reservedSteps != null) 'reserved_steps': reservedSteps,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (unitCode != null) 'unit_code': unitCode,
      if (imagePath != null) 'image_path': imagePath,
      if (currencyFractionDigits != null)
        'currency_fraction_digits': currencyFractionDigits,
      if (isActive != null) 'is_active': isActive,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? categoryId,
    Value<int>? priceMinor,
    Value<int?>? costMinor,
    Value<int>? stockSteps,
    Value<int>? reservedSteps,
    Value<String>? currencyCode,
    Value<String>? unitCode,
    Value<String?>? imagePath,
    Value<int>? currencyFractionDigits,
    Value<bool>? isActive,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return CatalogProductsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      priceMinor: priceMinor ?? this.priceMinor,
      costMinor: costMinor ?? this.costMinor,
      stockSteps: stockSteps ?? this.stockSteps,
      reservedSteps: reservedSteps ?? this.reservedSteps,
      currencyCode: currencyCode ?? this.currencyCode,
      unitCode: unitCode ?? this.unitCode,
      imagePath: imagePath ?? this.imagePath,
      currencyFractionDigits:
          currencyFractionDigits ?? this.currencyFractionDigits,
      isActive: isActive ?? this.isActive,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (priceMinor.present) {
      map['price_minor'] = Variable<int>(priceMinor.value);
    }
    if (costMinor.present) {
      map['cost_minor'] = Variable<int>(costMinor.value);
    }
    if (stockSteps.present) {
      map['stock_steps'] = Variable<int>(stockSteps.value);
    }
    if (reservedSteps.present) {
      map['reserved_steps'] = Variable<int>(reservedSteps.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (unitCode.present) {
      map['unit_code'] = Variable<String>(unitCode.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (currencyFractionDigits.present) {
      map['currency_fraction_digits'] = Variable<int>(
        currencyFractionDigits.value,
      );
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogProductsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('costMinor: $costMinor, ')
          ..write('stockSteps: $stockSteps, ')
          ..write('reservedSteps: $reservedSteps, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('unitCode: $unitCode, ')
          ..write('imagePath: $imagePath, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('isActive: $isActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductCostRecordsTable extends ProductCostRecords
    with TableInfo<$ProductCostRecordsTable, ProductCostRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductCostRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES catalog_products (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _costMinorMeta = const VerificationMeta(
    'costMinor',
  );
  @override
  late final GeneratedColumn<int> costMinor = GeneratedColumn<int>(
    'cost_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyFractionDigitsMeta =
      const VerificationMeta('currencyFractionDigits');
  @override
  late final GeneratedColumn<int> currencyFractionDigits = GeneratedColumn<int>(
    'currency_fraction_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitCodeMeta = const VerificationMeta(
    'unitCode',
  );
  @override
  late final GeneratedColumn<String> unitCode = GeneratedColumn<String>(
    'unit_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<int> recordedAt = GeneratedColumn<int>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    costMinor,
    currencyCode,
    currencyFractionDigits,
    unitCode,
    recordedAt,
    deviceId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_cost_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductCostRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('cost_minor')) {
      context.handle(
        _costMinorMeta,
        costMinor.isAcceptableOrUnknown(data['cost_minor']!, _costMinorMeta),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('currency_fraction_digits')) {
      context.handle(
        _currencyFractionDigitsMeta,
        currencyFractionDigits.isAcceptableOrUnknown(
          data['currency_fraction_digits']!,
          _currencyFractionDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyFractionDigitsMeta);
    }
    if (data.containsKey('unit_code')) {
      context.handle(
        _unitCodeMeta,
        unitCode.isAcceptableOrUnknown(data['unit_code']!, _unitCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_unitCodeMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductCostRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductCostRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      costMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cost_minor'],
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      currencyFractionDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}currency_fraction_digits'],
      )!,
      unitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_code'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
    );
  }

  @override
  $ProductCostRecordsTable createAlias(String alias) {
    return $ProductCostRecordsTable(attachedDatabase, alias);
  }
}

class ProductCostRecord extends DataClass
    implements Insertable<ProductCostRecord> {
  final int id;
  final String productId;
  final int? costMinor;
  final String currencyCode;
  final int currencyFractionDigits;
  final String unitCode;
  final int recordedAt;
  final String deviceId;
  const ProductCostRecord({
    required this.id,
    required this.productId,
    this.costMinor,
    required this.currencyCode,
    required this.currencyFractionDigits,
    required this.unitCode,
    required this.recordedAt,
    required this.deviceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || costMinor != null) {
      map['cost_minor'] = Variable<int>(costMinor);
    }
    map['currency_code'] = Variable<String>(currencyCode);
    map['currency_fraction_digits'] = Variable<int>(currencyFractionDigits);
    map['unit_code'] = Variable<String>(unitCode);
    map['recorded_at'] = Variable<int>(recordedAt);
    map['device_id'] = Variable<String>(deviceId);
    return map;
  }

  ProductCostRecordsCompanion toCompanion(bool nullToAbsent) {
    return ProductCostRecordsCompanion(
      id: Value(id),
      productId: Value(productId),
      costMinor: costMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(costMinor),
      currencyCode: Value(currencyCode),
      currencyFractionDigits: Value(currencyFractionDigits),
      unitCode: Value(unitCode),
      recordedAt: Value(recordedAt),
      deviceId: Value(deviceId),
    );
  }

  factory ProductCostRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductCostRecord(
      id: serializer.fromJson<int>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      costMinor: serializer.fromJson<int?>(json['costMinor']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      currencyFractionDigits: serializer.fromJson<int>(
        json['currencyFractionDigits'],
      ),
      unitCode: serializer.fromJson<String>(json['unitCode']),
      recordedAt: serializer.fromJson<int>(json['recordedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'productId': serializer.toJson<String>(productId),
      'costMinor': serializer.toJson<int?>(costMinor),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'currencyFractionDigits': serializer.toJson<int>(currencyFractionDigits),
      'unitCode': serializer.toJson<String>(unitCode),
      'recordedAt': serializer.toJson<int>(recordedAt),
      'deviceId': serializer.toJson<String>(deviceId),
    };
  }

  ProductCostRecord copyWith({
    int? id,
    String? productId,
    Value<int?> costMinor = const Value.absent(),
    String? currencyCode,
    int? currencyFractionDigits,
    String? unitCode,
    int? recordedAt,
    String? deviceId,
  }) => ProductCostRecord(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    costMinor: costMinor.present ? costMinor.value : this.costMinor,
    currencyCode: currencyCode ?? this.currencyCode,
    currencyFractionDigits:
        currencyFractionDigits ?? this.currencyFractionDigits,
    unitCode: unitCode ?? this.unitCode,
    recordedAt: recordedAt ?? this.recordedAt,
    deviceId: deviceId ?? this.deviceId,
  );
  ProductCostRecord copyWithCompanion(ProductCostRecordsCompanion data) {
    return ProductCostRecord(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      costMinor: data.costMinor.present ? data.costMinor.value : this.costMinor,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      currencyFractionDigits: data.currencyFractionDigits.present
          ? data.currencyFractionDigits.value
          : this.currencyFractionDigits,
      unitCode: data.unitCode.present ? data.unitCode.value : this.unitCode,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductCostRecord(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('costMinor: $costMinor, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('unitCode: $unitCode, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('deviceId: $deviceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    costMinor,
    currencyCode,
    currencyFractionDigits,
    unitCode,
    recordedAt,
    deviceId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductCostRecord &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.costMinor == this.costMinor &&
          other.currencyCode == this.currencyCode &&
          other.currencyFractionDigits == this.currencyFractionDigits &&
          other.unitCode == this.unitCode &&
          other.recordedAt == this.recordedAt &&
          other.deviceId == this.deviceId);
}

class ProductCostRecordsCompanion extends UpdateCompanion<ProductCostRecord> {
  final Value<int> id;
  final Value<String> productId;
  final Value<int?> costMinor;
  final Value<String> currencyCode;
  final Value<int> currencyFractionDigits;
  final Value<String> unitCode;
  final Value<int> recordedAt;
  final Value<String> deviceId;
  const ProductCostRecordsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.costMinor = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencyFractionDigits = const Value.absent(),
    this.unitCode = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
  });
  ProductCostRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String productId,
    this.costMinor = const Value.absent(),
    required String currencyCode,
    required int currencyFractionDigits,
    required String unitCode,
    required int recordedAt,
    required String deviceId,
  }) : productId = Value(productId),
       currencyCode = Value(currencyCode),
       currencyFractionDigits = Value(currencyFractionDigits),
       unitCode = Value(unitCode),
       recordedAt = Value(recordedAt),
       deviceId = Value(deviceId);
  static Insertable<ProductCostRecord> custom({
    Expression<int>? id,
    Expression<String>? productId,
    Expression<int>? costMinor,
    Expression<String>? currencyCode,
    Expression<int>? currencyFractionDigits,
    Expression<String>? unitCode,
    Expression<int>? recordedAt,
    Expression<String>? deviceId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (costMinor != null) 'cost_minor': costMinor,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (currencyFractionDigits != null)
        'currency_fraction_digits': currencyFractionDigits,
      if (unitCode != null) 'unit_code': unitCode,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (deviceId != null) 'device_id': deviceId,
    });
  }

  ProductCostRecordsCompanion copyWith({
    Value<int>? id,
    Value<String>? productId,
    Value<int?>? costMinor,
    Value<String>? currencyCode,
    Value<int>? currencyFractionDigits,
    Value<String>? unitCode,
    Value<int>? recordedAt,
    Value<String>? deviceId,
  }) {
    return ProductCostRecordsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      costMinor: costMinor ?? this.costMinor,
      currencyCode: currencyCode ?? this.currencyCode,
      currencyFractionDigits:
          currencyFractionDigits ?? this.currencyFractionDigits,
      unitCode: unitCode ?? this.unitCode,
      recordedAt: recordedAt ?? this.recordedAt,
      deviceId: deviceId ?? this.deviceId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (costMinor.present) {
      map['cost_minor'] = Variable<int>(costMinor.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (currencyFractionDigits.present) {
      map['currency_fraction_digits'] = Variable<int>(
        currencyFractionDigits.value,
      );
    }
    if (unitCode.present) {
      map['unit_code'] = Variable<String>(unitCode.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<int>(recordedAt.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductCostRecordsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('costMinor: $costMinor, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('unitCode: $unitCode, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('deviceId: $deviceId')
          ..write(')'))
        .toString();
  }
}

class $ProductPriceRecordsTable extends ProductPriceRecords
    with TableInfo<$ProductPriceRecordsTable, ProductPriceRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductPriceRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES catalog_products (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _priceMinorMeta = const VerificationMeta(
    'priceMinor',
  );
  @override
  late final GeneratedColumn<int> priceMinor = GeneratedColumn<int>(
    'price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyFractionDigitsMeta =
      const VerificationMeta('currencyFractionDigits');
  @override
  late final GeneratedColumn<int> currencyFractionDigits = GeneratedColumn<int>(
    'currency_fraction_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitCodeMeta = const VerificationMeta(
    'unitCode',
  );
  @override
  late final GeneratedColumn<String> unitCode = GeneratedColumn<String>(
    'unit_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<int> recordedAt = GeneratedColumn<int>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBaselineMeta = const VerificationMeta(
    'isBaseline',
  );
  @override
  late final GeneratedColumn<bool> isBaseline = GeneratedColumn<bool>(
    'is_baseline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_baseline" IN (0, 1))',
    ),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    priceMinor,
    currencyCode,
    currencyFractionDigits,
    unitCode,
    recordedAt,
    isBaseline,
    deviceId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_price_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductPriceRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('price_minor')) {
      context.handle(
        _priceMinorMeta,
        priceMinor.isAcceptableOrUnknown(data['price_minor']!, _priceMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_priceMinorMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('currency_fraction_digits')) {
      context.handle(
        _currencyFractionDigitsMeta,
        currencyFractionDigits.isAcceptableOrUnknown(
          data['currency_fraction_digits']!,
          _currencyFractionDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyFractionDigitsMeta);
    }
    if (data.containsKey('unit_code')) {
      context.handle(
        _unitCodeMeta,
        unitCode.isAcceptableOrUnknown(data['unit_code']!, _unitCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_unitCodeMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('is_baseline')) {
      context.handle(
        _isBaselineMeta,
        isBaseline.isAcceptableOrUnknown(data['is_baseline']!, _isBaselineMeta),
      );
    } else if (isInserting) {
      context.missing(_isBaselineMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductPriceRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductPriceRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      priceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_minor'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      currencyFractionDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}currency_fraction_digits'],
      )!,
      unitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_code'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at'],
      )!,
      isBaseline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_baseline'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
    );
  }

  @override
  $ProductPriceRecordsTable createAlias(String alias) {
    return $ProductPriceRecordsTable(attachedDatabase, alias);
  }
}

class ProductPriceRecord extends DataClass
    implements Insertable<ProductPriceRecord> {
  final int id;
  final String productId;
  final int priceMinor;
  final String currencyCode;
  final int currencyFractionDigits;
  final String unitCode;
  final int recordedAt;
  final bool isBaseline;
  final String deviceId;
  const ProductPriceRecord({
    required this.id,
    required this.productId,
    required this.priceMinor,
    required this.currencyCode,
    required this.currencyFractionDigits,
    required this.unitCode,
    required this.recordedAt,
    required this.isBaseline,
    required this.deviceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['product_id'] = Variable<String>(productId);
    map['price_minor'] = Variable<int>(priceMinor);
    map['currency_code'] = Variable<String>(currencyCode);
    map['currency_fraction_digits'] = Variable<int>(currencyFractionDigits);
    map['unit_code'] = Variable<String>(unitCode);
    map['recorded_at'] = Variable<int>(recordedAt);
    map['is_baseline'] = Variable<bool>(isBaseline);
    map['device_id'] = Variable<String>(deviceId);
    return map;
  }

  ProductPriceRecordsCompanion toCompanion(bool nullToAbsent) {
    return ProductPriceRecordsCompanion(
      id: Value(id),
      productId: Value(productId),
      priceMinor: Value(priceMinor),
      currencyCode: Value(currencyCode),
      currencyFractionDigits: Value(currencyFractionDigits),
      unitCode: Value(unitCode),
      recordedAt: Value(recordedAt),
      isBaseline: Value(isBaseline),
      deviceId: Value(deviceId),
    );
  }

  factory ProductPriceRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductPriceRecord(
      id: serializer.fromJson<int>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      priceMinor: serializer.fromJson<int>(json['priceMinor']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      currencyFractionDigits: serializer.fromJson<int>(
        json['currencyFractionDigits'],
      ),
      unitCode: serializer.fromJson<String>(json['unitCode']),
      recordedAt: serializer.fromJson<int>(json['recordedAt']),
      isBaseline: serializer.fromJson<bool>(json['isBaseline']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'productId': serializer.toJson<String>(productId),
      'priceMinor': serializer.toJson<int>(priceMinor),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'currencyFractionDigits': serializer.toJson<int>(currencyFractionDigits),
      'unitCode': serializer.toJson<String>(unitCode),
      'recordedAt': serializer.toJson<int>(recordedAt),
      'isBaseline': serializer.toJson<bool>(isBaseline),
      'deviceId': serializer.toJson<String>(deviceId),
    };
  }

  ProductPriceRecord copyWith({
    int? id,
    String? productId,
    int? priceMinor,
    String? currencyCode,
    int? currencyFractionDigits,
    String? unitCode,
    int? recordedAt,
    bool? isBaseline,
    String? deviceId,
  }) => ProductPriceRecord(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    priceMinor: priceMinor ?? this.priceMinor,
    currencyCode: currencyCode ?? this.currencyCode,
    currencyFractionDigits:
        currencyFractionDigits ?? this.currencyFractionDigits,
    unitCode: unitCode ?? this.unitCode,
    recordedAt: recordedAt ?? this.recordedAt,
    isBaseline: isBaseline ?? this.isBaseline,
    deviceId: deviceId ?? this.deviceId,
  );
  ProductPriceRecord copyWithCompanion(ProductPriceRecordsCompanion data) {
    return ProductPriceRecord(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      priceMinor: data.priceMinor.present
          ? data.priceMinor.value
          : this.priceMinor,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      currencyFractionDigits: data.currencyFractionDigits.present
          ? data.currencyFractionDigits.value
          : this.currencyFractionDigits,
      unitCode: data.unitCode.present ? data.unitCode.value : this.unitCode,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      isBaseline: data.isBaseline.present
          ? data.isBaseline.value
          : this.isBaseline,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductPriceRecord(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('unitCode: $unitCode, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('isBaseline: $isBaseline, ')
          ..write('deviceId: $deviceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    priceMinor,
    currencyCode,
    currencyFractionDigits,
    unitCode,
    recordedAt,
    isBaseline,
    deviceId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductPriceRecord &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.priceMinor == this.priceMinor &&
          other.currencyCode == this.currencyCode &&
          other.currencyFractionDigits == this.currencyFractionDigits &&
          other.unitCode == this.unitCode &&
          other.recordedAt == this.recordedAt &&
          other.isBaseline == this.isBaseline &&
          other.deviceId == this.deviceId);
}

class ProductPriceRecordsCompanion extends UpdateCompanion<ProductPriceRecord> {
  final Value<int> id;
  final Value<String> productId;
  final Value<int> priceMinor;
  final Value<String> currencyCode;
  final Value<int> currencyFractionDigits;
  final Value<String> unitCode;
  final Value<int> recordedAt;
  final Value<bool> isBaseline;
  final Value<String> deviceId;
  const ProductPriceRecordsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.priceMinor = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencyFractionDigits = const Value.absent(),
    this.unitCode = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.isBaseline = const Value.absent(),
    this.deviceId = const Value.absent(),
  });
  ProductPriceRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String productId,
    required int priceMinor,
    required String currencyCode,
    required int currencyFractionDigits,
    required String unitCode,
    required int recordedAt,
    required bool isBaseline,
    required String deviceId,
  }) : productId = Value(productId),
       priceMinor = Value(priceMinor),
       currencyCode = Value(currencyCode),
       currencyFractionDigits = Value(currencyFractionDigits),
       unitCode = Value(unitCode),
       recordedAt = Value(recordedAt),
       isBaseline = Value(isBaseline),
       deviceId = Value(deviceId);
  static Insertable<ProductPriceRecord> custom({
    Expression<int>? id,
    Expression<String>? productId,
    Expression<int>? priceMinor,
    Expression<String>? currencyCode,
    Expression<int>? currencyFractionDigits,
    Expression<String>? unitCode,
    Expression<int>? recordedAt,
    Expression<bool>? isBaseline,
    Expression<String>? deviceId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (priceMinor != null) 'price_minor': priceMinor,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (currencyFractionDigits != null)
        'currency_fraction_digits': currencyFractionDigits,
      if (unitCode != null) 'unit_code': unitCode,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (isBaseline != null) 'is_baseline': isBaseline,
      if (deviceId != null) 'device_id': deviceId,
    });
  }

  ProductPriceRecordsCompanion copyWith({
    Value<int>? id,
    Value<String>? productId,
    Value<int>? priceMinor,
    Value<String>? currencyCode,
    Value<int>? currencyFractionDigits,
    Value<String>? unitCode,
    Value<int>? recordedAt,
    Value<bool>? isBaseline,
    Value<String>? deviceId,
  }) {
    return ProductPriceRecordsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      priceMinor: priceMinor ?? this.priceMinor,
      currencyCode: currencyCode ?? this.currencyCode,
      currencyFractionDigits:
          currencyFractionDigits ?? this.currencyFractionDigits,
      unitCode: unitCode ?? this.unitCode,
      recordedAt: recordedAt ?? this.recordedAt,
      isBaseline: isBaseline ?? this.isBaseline,
      deviceId: deviceId ?? this.deviceId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (priceMinor.present) {
      map['price_minor'] = Variable<int>(priceMinor.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (currencyFractionDigits.present) {
      map['currency_fraction_digits'] = Variable<int>(
        currencyFractionDigits.value,
      );
    }
    if (unitCode.present) {
      map['unit_code'] = Variable<String>(unitCode.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<int>(recordedAt.value);
    }
    if (isBaseline.present) {
      map['is_baseline'] = Variable<bool>(isBaseline.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductPriceRecordsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('unitCode: $unitCode, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('isBaseline: $isBaseline, ')
          ..write('deviceId: $deviceId')
          ..write(')'))
        .toString();
  }
}

class $CatalogBarcodesTable extends CatalogBarcodes
    with TableInfo<$CatalogBarcodesTable, CatalogBarcode> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogBarcodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES catalog_products (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _symbologyMeta = const VerificationMeta(
    'symbology',
  );
  @override
  late final GeneratedColumn<String> symbology = GeneratedColumn<String>(
    'symbology',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    value,
    symbology,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_barcodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogBarcode> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('symbology')) {
      context.handle(
        _symbologyMeta,
        symbology.isAcceptableOrUnknown(data['symbology']!, _symbologyMeta),
      );
    } else if (isInserting) {
      context.missing(_symbologyMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogBarcode map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogBarcode(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      symbology: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbology'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $CatalogBarcodesTable createAlias(String alias) {
    return $CatalogBarcodesTable(attachedDatabase, alias);
  }
}

class CatalogBarcode extends DataClass implements Insertable<CatalogBarcode> {
  final String id;
  final String productId;
  final String value;
  final String symbology;
  final String deviceId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int rowVersion;
  const CatalogBarcode({
    required this.id,
    required this.productId,
    required this.value,
    required this.symbology,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['value'] = Variable<String>(value);
    map['symbology'] = Variable<String>(symbology);
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  CatalogBarcodesCompanion toCompanion(bool nullToAbsent) {
    return CatalogBarcodesCompanion(
      id: Value(id),
      productId: Value(productId),
      value: Value(value),
      symbology: Value(symbology),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory CatalogBarcode.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogBarcode(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      value: serializer.fromJson<String>(json['value']),
      symbology: serializer.fromJson<String>(json['symbology']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'value': serializer.toJson<String>(value),
      'symbology': serializer.toJson<String>(symbology),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  CatalogBarcode copyWith({
    String? id,
    String? productId,
    String? value,
    String? symbology,
    String? deviceId,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? rowVersion,
  }) => CatalogBarcode(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    value: value ?? this.value,
    symbology: symbology ?? this.symbology,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  CatalogBarcode copyWithCompanion(CatalogBarcodesCompanion data) {
    return CatalogBarcode(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      value: data.value.present ? data.value.value : this.value,
      symbology: data.symbology.present ? data.symbology.value : this.symbology,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogBarcode(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('value: $value, ')
          ..write('symbology: $symbology, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    value,
    symbology,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogBarcode &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.value == this.value &&
          other.symbology == this.symbology &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.rowVersion == this.rowVersion);
}

class CatalogBarcodesCompanion extends UpdateCompanion<CatalogBarcode> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> value;
  final Value<String> symbology;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const CatalogBarcodesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.value = const Value.absent(),
    this.symbology = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogBarcodesCompanion.insert({
    required String id,
    required String productId,
    required String value,
    required String symbology,
    required String deviceId,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       value = Value(value),
       symbology = Value(symbology),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<CatalogBarcode> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? value,
    Expression<String>? symbology,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (value != null) 'value': value,
      if (symbology != null) 'symbology': symbology,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogBarcodesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? value,
    Value<String>? symbology,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return CatalogBarcodesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      value: value ?? this.value,
      symbology: symbology ?? this.symbology,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (symbology.present) {
      map['symbology'] = Variable<String>(symbology.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogBarcodesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('value: $value, ')
          ..write('symbology: $symbology, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DiscountRulesTable extends DiscountRules
    with TableInfo<$DiscountRulesTable, DiscountRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DiscountRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _couponCodeMeta = const VerificationMeta(
    'couponCode',
  );
  @override
  late final GeneratedColumn<String> couponCode = GeneratedColumn<String>(
    'coupon_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<int> value = GeneratedColumn<int>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyFractionDigitsMeta =
      const VerificationMeta('currencyFractionDigits');
  @override
  late final GeneratedColumn<int> currencyFractionDigits = GeneratedColumn<int>(
    'currency_fraction_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minimumSubtotalMinorMeta =
      const VerificationMeta('minimumSubtotalMinor');
  @override
  late final GeneratedColumn<int> minimumSubtotalMinor = GeneratedColumn<int>(
    'minimum_subtotal_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  @override
  late final GeneratedColumn<int> startsAt = GeneratedColumn<int>(
    'starts_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  @override
  late final GeneratedColumn<int> endsAt = GeneratedColumn<int>(
    'ends_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    couponCode,
    scope,
    targetId,
    kind,
    value,
    currencyCode,
    currencyFractionDigits,
    minimumSubtotalMinor,
    startsAt,
    endsAt,
    isActive,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'discount_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<DiscountRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('coupon_code')) {
      context.handle(
        _couponCodeMeta,
        couponCode.isAcceptableOrUnknown(data['coupon_code']!, _couponCodeMeta),
      );
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('currency_fraction_digits')) {
      context.handle(
        _currencyFractionDigitsMeta,
        currencyFractionDigits.isAcceptableOrUnknown(
          data['currency_fraction_digits']!,
          _currencyFractionDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyFractionDigitsMeta);
    }
    if (data.containsKey('minimum_subtotal_minor')) {
      context.handle(
        _minimumSubtotalMinorMeta,
        minimumSubtotalMinor.isAcceptableOrUnknown(
          data['minimum_subtotal_minor']!,
          _minimumSubtotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minimumSubtotalMinorMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DiscountRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DiscountRule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      couponCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coupon_code'],
      ),
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}value'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      currencyFractionDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}currency_fraction_digits'],
      )!,
      minimumSubtotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minimum_subtotal_minor'],
      )!,
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starts_at'],
      ),
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ends_at'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $DiscountRulesTable createAlias(String alias) {
    return $DiscountRulesTable(attachedDatabase, alias);
  }
}

class DiscountRule extends DataClass implements Insertable<DiscountRule> {
  final String id;
  final String name;
  final String? couponCode;
  final String scope;
  final String? targetId;
  final String kind;
  final int value;
  final String currencyCode;
  final int currencyFractionDigits;
  final int minimumSubtotalMinor;
  final int? startsAt;
  final int? endsAt;
  final bool isActive;
  final String deviceId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int rowVersion;
  const DiscountRule({
    required this.id,
    required this.name,
    this.couponCode,
    required this.scope,
    this.targetId,
    required this.kind,
    required this.value,
    required this.currencyCode,
    required this.currencyFractionDigits,
    required this.minimumSubtotalMinor,
    this.startsAt,
    this.endsAt,
    required this.isActive,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || couponCode != null) {
      map['coupon_code'] = Variable<String>(couponCode);
    }
    map['scope'] = Variable<String>(scope);
    if (!nullToAbsent || targetId != null) {
      map['target_id'] = Variable<String>(targetId);
    }
    map['kind'] = Variable<String>(kind);
    map['value'] = Variable<int>(value);
    map['currency_code'] = Variable<String>(currencyCode);
    map['currency_fraction_digits'] = Variable<int>(currencyFractionDigits);
    map['minimum_subtotal_minor'] = Variable<int>(minimumSubtotalMinor);
    if (!nullToAbsent || startsAt != null) {
      map['starts_at'] = Variable<int>(startsAt);
    }
    if (!nullToAbsent || endsAt != null) {
      map['ends_at'] = Variable<int>(endsAt);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  DiscountRulesCompanion toCompanion(bool nullToAbsent) {
    return DiscountRulesCompanion(
      id: Value(id),
      name: Value(name),
      couponCode: couponCode == null && nullToAbsent
          ? const Value.absent()
          : Value(couponCode),
      scope: Value(scope),
      targetId: targetId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetId),
      kind: Value(kind),
      value: Value(value),
      currencyCode: Value(currencyCode),
      currencyFractionDigits: Value(currencyFractionDigits),
      minimumSubtotalMinor: Value(minimumSubtotalMinor),
      startsAt: startsAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startsAt),
      endsAt: endsAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endsAt),
      isActive: Value(isActive),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory DiscountRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DiscountRule(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      couponCode: serializer.fromJson<String?>(json['couponCode']),
      scope: serializer.fromJson<String>(json['scope']),
      targetId: serializer.fromJson<String?>(json['targetId']),
      kind: serializer.fromJson<String>(json['kind']),
      value: serializer.fromJson<int>(json['value']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      currencyFractionDigits: serializer.fromJson<int>(
        json['currencyFractionDigits'],
      ),
      minimumSubtotalMinor: serializer.fromJson<int>(
        json['minimumSubtotalMinor'],
      ),
      startsAt: serializer.fromJson<int?>(json['startsAt']),
      endsAt: serializer.fromJson<int?>(json['endsAt']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'couponCode': serializer.toJson<String?>(couponCode),
      'scope': serializer.toJson<String>(scope),
      'targetId': serializer.toJson<String?>(targetId),
      'kind': serializer.toJson<String>(kind),
      'value': serializer.toJson<int>(value),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'currencyFractionDigits': serializer.toJson<int>(currencyFractionDigits),
      'minimumSubtotalMinor': serializer.toJson<int>(minimumSubtotalMinor),
      'startsAt': serializer.toJson<int?>(startsAt),
      'endsAt': serializer.toJson<int?>(endsAt),
      'isActive': serializer.toJson<bool>(isActive),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  DiscountRule copyWith({
    String? id,
    String? name,
    Value<String?> couponCode = const Value.absent(),
    String? scope,
    Value<String?> targetId = const Value.absent(),
    String? kind,
    int? value,
    String? currencyCode,
    int? currencyFractionDigits,
    int? minimumSubtotalMinor,
    Value<int?> startsAt = const Value.absent(),
    Value<int?> endsAt = const Value.absent(),
    bool? isActive,
    String? deviceId,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? rowVersion,
  }) => DiscountRule(
    id: id ?? this.id,
    name: name ?? this.name,
    couponCode: couponCode.present ? couponCode.value : this.couponCode,
    scope: scope ?? this.scope,
    targetId: targetId.present ? targetId.value : this.targetId,
    kind: kind ?? this.kind,
    value: value ?? this.value,
    currencyCode: currencyCode ?? this.currencyCode,
    currencyFractionDigits:
        currencyFractionDigits ?? this.currencyFractionDigits,
    minimumSubtotalMinor: minimumSubtotalMinor ?? this.minimumSubtotalMinor,
    startsAt: startsAt.present ? startsAt.value : this.startsAt,
    endsAt: endsAt.present ? endsAt.value : this.endsAt,
    isActive: isActive ?? this.isActive,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  DiscountRule copyWithCompanion(DiscountRulesCompanion data) {
    return DiscountRule(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      couponCode: data.couponCode.present
          ? data.couponCode.value
          : this.couponCode,
      scope: data.scope.present ? data.scope.value : this.scope,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      currencyFractionDigits: data.currencyFractionDigits.present
          ? data.currencyFractionDigits.value
          : this.currencyFractionDigits,
      minimumSubtotalMinor: data.minimumSubtotalMinor.present
          ? data.minimumSubtotalMinor.value
          : this.minimumSubtotalMinor,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DiscountRule(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('couponCode: $couponCode, ')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('minimumSubtotalMinor: $minimumSubtotalMinor, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('isActive: $isActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    couponCode,
    scope,
    targetId,
    kind,
    value,
    currencyCode,
    currencyFractionDigits,
    minimumSubtotalMinor,
    startsAt,
    endsAt,
    isActive,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DiscountRule &&
          other.id == this.id &&
          other.name == this.name &&
          other.couponCode == this.couponCode &&
          other.scope == this.scope &&
          other.targetId == this.targetId &&
          other.kind == this.kind &&
          other.value == this.value &&
          other.currencyCode == this.currencyCode &&
          other.currencyFractionDigits == this.currencyFractionDigits &&
          other.minimumSubtotalMinor == this.minimumSubtotalMinor &&
          other.startsAt == this.startsAt &&
          other.endsAt == this.endsAt &&
          other.isActive == this.isActive &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.rowVersion == this.rowVersion);
}

class DiscountRulesCompanion extends UpdateCompanion<DiscountRule> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> couponCode;
  final Value<String> scope;
  final Value<String?> targetId;
  final Value<String> kind;
  final Value<int> value;
  final Value<String> currencyCode;
  final Value<int> currencyFractionDigits;
  final Value<int> minimumSubtotalMinor;
  final Value<int?> startsAt;
  final Value<int?> endsAt;
  final Value<bool> isActive;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const DiscountRulesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.couponCode = const Value.absent(),
    this.scope = const Value.absent(),
    this.targetId = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencyFractionDigits = const Value.absent(),
    this.minimumSubtotalMinor = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.isActive = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DiscountRulesCompanion.insert({
    required String id,
    required String name,
    this.couponCode = const Value.absent(),
    required String scope,
    this.targetId = const Value.absent(),
    required String kind,
    required int value,
    required String currencyCode,
    required int currencyFractionDigits,
    required int minimumSubtotalMinor,
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.isActive = const Value.absent(),
    required String deviceId,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       scope = Value(scope),
       kind = Value(kind),
       value = Value(value),
       currencyCode = Value(currencyCode),
       currencyFractionDigits = Value(currencyFractionDigits),
       minimumSubtotalMinor = Value(minimumSubtotalMinor),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<DiscountRule> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? couponCode,
    Expression<String>? scope,
    Expression<String>? targetId,
    Expression<String>? kind,
    Expression<int>? value,
    Expression<String>? currencyCode,
    Expression<int>? currencyFractionDigits,
    Expression<int>? minimumSubtotalMinor,
    Expression<int>? startsAt,
    Expression<int>? endsAt,
    Expression<bool>? isActive,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (couponCode != null) 'coupon_code': couponCode,
      if (scope != null) 'scope': scope,
      if (targetId != null) 'target_id': targetId,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (currencyFractionDigits != null)
        'currency_fraction_digits': currencyFractionDigits,
      if (minimumSubtotalMinor != null)
        'minimum_subtotal_minor': minimumSubtotalMinor,
      if (startsAt != null) 'starts_at': startsAt,
      if (endsAt != null) 'ends_at': endsAt,
      if (isActive != null) 'is_active': isActive,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DiscountRulesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? couponCode,
    Value<String>? scope,
    Value<String?>? targetId,
    Value<String>? kind,
    Value<int>? value,
    Value<String>? currencyCode,
    Value<int>? currencyFractionDigits,
    Value<int>? minimumSubtotalMinor,
    Value<int?>? startsAt,
    Value<int?>? endsAt,
    Value<bool>? isActive,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return DiscountRulesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      couponCode: couponCode ?? this.couponCode,
      scope: scope ?? this.scope,
      targetId: targetId ?? this.targetId,
      kind: kind ?? this.kind,
      value: value ?? this.value,
      currencyCode: currencyCode ?? this.currencyCode,
      currencyFractionDigits:
          currencyFractionDigits ?? this.currencyFractionDigits,
      minimumSubtotalMinor: minimumSubtotalMinor ?? this.minimumSubtotalMinor,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      isActive: isActive ?? this.isActive,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (couponCode.present) {
      map['coupon_code'] = Variable<String>(couponCode.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (value.present) {
      map['value'] = Variable<int>(value.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (currencyFractionDigits.present) {
      map['currency_fraction_digits'] = Variable<int>(
        currencyFractionDigits.value,
      );
    }
    if (minimumSubtotalMinor.present) {
      map['minimum_subtotal_minor'] = Variable<int>(minimumSubtotalMinor.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<int>(startsAt.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<int>(endsAt.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DiscountRulesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('couponCode: $couponCode, ')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('minimumSubtotalMinor: $minimumSubtotalMinor, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('isActive: $isActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TaxRuleRecordsTable extends TaxRuleRecords
    with TableInfo<$TaxRuleRecordsTable, TaxRuleRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaxRuleRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateBasisPointsMeta = const VerificationMeta(
    'rateBasisPoints',
  );
  @override
  late final GeneratedColumn<int> rateBasisPoints = GeneratedColumn<int>(
    'rate_basis_points',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    scope,
    targetId,
    mode,
    rateBasisPoints,
    isActive,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tax_rule_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaxRuleRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('rate_basis_points')) {
      context.handle(
        _rateBasisPointsMeta,
        rateBasisPoints.isAcceptableOrUnknown(
          data['rate_basis_points']!,
          _rateBasisPointsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rateBasisPointsMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaxRuleRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaxRuleRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      ),
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      rateBasisPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rate_basis_points'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $TaxRuleRecordsTable createAlias(String alias) {
    return $TaxRuleRecordsTable(attachedDatabase, alias);
  }
}

class TaxRuleRecord extends DataClass implements Insertable<TaxRuleRecord> {
  final String id;
  final String name;
  final String scope;
  final String? targetId;
  final String mode;
  final int rateBasisPoints;
  final bool isActive;
  final String deviceId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int rowVersion;
  const TaxRuleRecord({
    required this.id,
    required this.name,
    required this.scope,
    this.targetId,
    required this.mode,
    required this.rateBasisPoints,
    required this.isActive,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['scope'] = Variable<String>(scope);
    if (!nullToAbsent || targetId != null) {
      map['target_id'] = Variable<String>(targetId);
    }
    map['mode'] = Variable<String>(mode);
    map['rate_basis_points'] = Variable<int>(rateBasisPoints);
    map['is_active'] = Variable<bool>(isActive);
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  TaxRuleRecordsCompanion toCompanion(bool nullToAbsent) {
    return TaxRuleRecordsCompanion(
      id: Value(id),
      name: Value(name),
      scope: Value(scope),
      targetId: targetId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetId),
      mode: Value(mode),
      rateBasisPoints: Value(rateBasisPoints),
      isActive: Value(isActive),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory TaxRuleRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaxRuleRecord(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      scope: serializer.fromJson<String>(json['scope']),
      targetId: serializer.fromJson<String?>(json['targetId']),
      mode: serializer.fromJson<String>(json['mode']),
      rateBasisPoints: serializer.fromJson<int>(json['rateBasisPoints']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'scope': serializer.toJson<String>(scope),
      'targetId': serializer.toJson<String?>(targetId),
      'mode': serializer.toJson<String>(mode),
      'rateBasisPoints': serializer.toJson<int>(rateBasisPoints),
      'isActive': serializer.toJson<bool>(isActive),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  TaxRuleRecord copyWith({
    String? id,
    String? name,
    String? scope,
    Value<String?> targetId = const Value.absent(),
    String? mode,
    int? rateBasisPoints,
    bool? isActive,
    String? deviceId,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? rowVersion,
  }) => TaxRuleRecord(
    id: id ?? this.id,
    name: name ?? this.name,
    scope: scope ?? this.scope,
    targetId: targetId.present ? targetId.value : this.targetId,
    mode: mode ?? this.mode,
    rateBasisPoints: rateBasisPoints ?? this.rateBasisPoints,
    isActive: isActive ?? this.isActive,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  TaxRuleRecord copyWithCompanion(TaxRuleRecordsCompanion data) {
    return TaxRuleRecord(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      scope: data.scope.present ? data.scope.value : this.scope,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      mode: data.mode.present ? data.mode.value : this.mode,
      rateBasisPoints: data.rateBasisPoints.present
          ? data.rateBasisPoints.value
          : this.rateBasisPoints,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaxRuleRecord(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('mode: $mode, ')
          ..write('rateBasisPoints: $rateBasisPoints, ')
          ..write('isActive: $isActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    scope,
    targetId,
    mode,
    rateBasisPoints,
    isActive,
    deviceId,
    createdAt,
    updatedAt,
    deletedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaxRuleRecord &&
          other.id == this.id &&
          other.name == this.name &&
          other.scope == this.scope &&
          other.targetId == this.targetId &&
          other.mode == this.mode &&
          other.rateBasisPoints == this.rateBasisPoints &&
          other.isActive == this.isActive &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.rowVersion == this.rowVersion);
}

class TaxRuleRecordsCompanion extends UpdateCompanion<TaxRuleRecord> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> scope;
  final Value<String?> targetId;
  final Value<String> mode;
  final Value<int> rateBasisPoints;
  final Value<bool> isActive;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const TaxRuleRecordsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.scope = const Value.absent(),
    this.targetId = const Value.absent(),
    this.mode = const Value.absent(),
    this.rateBasisPoints = const Value.absent(),
    this.isActive = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaxRuleRecordsCompanion.insert({
    required String id,
    required String name,
    required String scope,
    this.targetId = const Value.absent(),
    required String mode,
    required int rateBasisPoints,
    this.isActive = const Value.absent(),
    required String deviceId,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       scope = Value(scope),
       mode = Value(mode),
       rateBasisPoints = Value(rateBasisPoints),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<TaxRuleRecord> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? scope,
    Expression<String>? targetId,
    Expression<String>? mode,
    Expression<int>? rateBasisPoints,
    Expression<bool>? isActive,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (scope != null) 'scope': scope,
      if (targetId != null) 'target_id': targetId,
      if (mode != null) 'mode': mode,
      if (rateBasisPoints != null) 'rate_basis_points': rateBasisPoints,
      if (isActive != null) 'is_active': isActive,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaxRuleRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? scope,
    Value<String?>? targetId,
    Value<String>? mode,
    Value<int>? rateBasisPoints,
    Value<bool>? isActive,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return TaxRuleRecordsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      scope: scope ?? this.scope,
      targetId: targetId ?? this.targetId,
      mode: mode ?? this.mode,
      rateBasisPoints: rateBasisPoints ?? this.rateBasisPoints,
      isActive: isActive ?? this.isActive,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (rateBasisPoints.present) {
      map['rate_basis_points'] = Variable<int>(rateBasisPoints.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaxRuleRecordsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('mode: $mode, ')
          ..write('rateBasisPoints: $rateBasisPoints, ')
          ..write('isActive: $isActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedDraftRecordsTable extends SavedDraftRecords
    with TableInfo<$SavedDraftRecordsTable, SavedDraftRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedDraftRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES store_profiles (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _couponCodeMeta = const VerificationMeta(
    'couponCode',
  );
  @override
  late final GeneratedColumn<String> couponCode = GeneratedColumn<String>(
    'coupon_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    storeId,
    title,
    state,
    payload,
    couponCode,
    createdAt,
    updatedAt,
    rowVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_draft_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedDraftRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('coupon_code')) {
      context.handle(
        _couponCodeMeta,
        couponCode.isAcceptableOrUnknown(data['coupon_code']!, _couponCodeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedDraftRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedDraftRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      couponCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coupon_code'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
    );
  }

  @override
  $SavedDraftRecordsTable createAlias(String alias) {
    return $SavedDraftRecordsTable(attachedDatabase, alias);
  }
}

class SavedDraftRecord extends DataClass
    implements Insertable<SavedDraftRecord> {
  final String id;
  final String storeId;
  final String title;
  final String state;
  final String payload;
  final String? couponCode;
  final int createdAt;
  final int updatedAt;
  final int rowVersion;
  const SavedDraftRecord({
    required this.id,
    required this.storeId,
    required this.title,
    required this.state,
    required this.payload,
    this.couponCode,
    required this.createdAt,
    required this.updatedAt,
    required this.rowVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['store_id'] = Variable<String>(storeId);
    map['title'] = Variable<String>(title);
    map['state'] = Variable<String>(state);
    map['payload'] = Variable<String>(payload);
    if (!nullToAbsent || couponCode != null) {
      map['coupon_code'] = Variable<String>(couponCode);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['row_version'] = Variable<int>(rowVersion);
    return map;
  }

  SavedDraftRecordsCompanion toCompanion(bool nullToAbsent) {
    return SavedDraftRecordsCompanion(
      id: Value(id),
      storeId: Value(storeId),
      title: Value(title),
      state: Value(state),
      payload: Value(payload),
      couponCode: couponCode == null && nullToAbsent
          ? const Value.absent()
          : Value(couponCode),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      rowVersion: Value(rowVersion),
    );
  }

  factory SavedDraftRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedDraftRecord(
      id: serializer.fromJson<String>(json['id']),
      storeId: serializer.fromJson<String>(json['storeId']),
      title: serializer.fromJson<String>(json['title']),
      state: serializer.fromJson<String>(json['state']),
      payload: serializer.fromJson<String>(json['payload']),
      couponCode: serializer.fromJson<String?>(json['couponCode']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'storeId': serializer.toJson<String>(storeId),
      'title': serializer.toJson<String>(title),
      'state': serializer.toJson<String>(state),
      'payload': serializer.toJson<String>(payload),
      'couponCode': serializer.toJson<String?>(couponCode),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
    };
  }

  SavedDraftRecord copyWith({
    String? id,
    String? storeId,
    String? title,
    String? state,
    String? payload,
    Value<String?> couponCode = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    int? rowVersion,
  }) => SavedDraftRecord(
    id: id ?? this.id,
    storeId: storeId ?? this.storeId,
    title: title ?? this.title,
    state: state ?? this.state,
    payload: payload ?? this.payload,
    couponCode: couponCode.present ? couponCode.value : this.couponCode,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    rowVersion: rowVersion ?? this.rowVersion,
  );
  SavedDraftRecord copyWithCompanion(SavedDraftRecordsCompanion data) {
    return SavedDraftRecord(
      id: data.id.present ? data.id.value : this.id,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      title: data.title.present ? data.title.value : this.title,
      state: data.state.present ? data.state.value : this.state,
      payload: data.payload.present ? data.payload.value : this.payload,
      couponCode: data.couponCode.present
          ? data.couponCode.value
          : this.couponCode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedDraftRecord(')
          ..write('id: $id, ')
          ..write('storeId: $storeId, ')
          ..write('title: $title, ')
          ..write('state: $state, ')
          ..write('payload: $payload, ')
          ..write('couponCode: $couponCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowVersion: $rowVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    storeId,
    title,
    state,
    payload,
    couponCode,
    createdAt,
    updatedAt,
    rowVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedDraftRecord &&
          other.id == this.id &&
          other.storeId == this.storeId &&
          other.title == this.title &&
          other.state == this.state &&
          other.payload == this.payload &&
          other.couponCode == this.couponCode &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.rowVersion == this.rowVersion);
}

class SavedDraftRecordsCompanion extends UpdateCompanion<SavedDraftRecord> {
  final Value<String> id;
  final Value<String> storeId;
  final Value<String> title;
  final Value<String> state;
  final Value<String> payload;
  final Value<String?> couponCode;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowVersion;
  final Value<int> rowid;
  const SavedDraftRecordsCompanion({
    this.id = const Value.absent(),
    this.storeId = const Value.absent(),
    this.title = const Value.absent(),
    this.state = const Value.absent(),
    this.payload = const Value.absent(),
    this.couponCode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedDraftRecordsCompanion.insert({
    required String id,
    required String storeId,
    required String title,
    required String state,
    required String payload,
    this.couponCode = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    required int rowVersion,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       storeId = Value(storeId),
       title = Value(title),
       state = Value(state),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<SavedDraftRecord> custom({
    Expression<String>? id,
    Expression<String>? storeId,
    Expression<String>? title,
    Expression<String>? state,
    Expression<String>? payload,
    Expression<String>? couponCode,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (storeId != null) 'store_id': storeId,
      if (title != null) 'title': title,
      if (state != null) 'state': state,
      if (payload != null) 'payload': payload,
      if (couponCode != null) 'coupon_code': couponCode,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedDraftRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? storeId,
    Value<String>? title,
    Value<String>? state,
    Value<String>? payload,
    Value<String?>? couponCode,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowVersion,
    Value<int>? rowid,
  }) {
    return SavedDraftRecordsCompanion(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      title: title ?? this.title,
      state: state ?? this.state,
      payload: payload ?? this.payload,
      couponCode: couponCode ?? this.couponCode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (couponCode.present) {
      map['coupon_code'] = Variable<String>(couponCode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedDraftRecordsCompanion(')
          ..write('id: $id, ')
          ..write('storeId: $storeId, ')
          ..write('title: $title, ')
          ..write('state: $state, ')
          ..write('payload: $payload, ')
          ..write('couponCode: $couponCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomerRecordsTable extends CustomerRecords
    with TableInfo<$CustomerRecordsTable, CustomerRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomerRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES store_profiles (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _identificationMeta = const VerificationMeta(
    'identification',
  );
  @override
  late final GeneratedColumn<String> identification = GeneratedColumn<String>(
    'identification',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fractionDigitsMeta = const VerificationMeta(
    'fractionDigits',
  );
  @override
  late final GeneratedColumn<int> fractionDigits = GeneratedColumn<int>(
    'fraction_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balanceMinorMeta = const VerificationMeta(
    'balanceMinor',
  );
  @override
  late final GeneratedColumn<int> balanceMinor = GeneratedColumn<int>(
    'balance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowVersionMeta = const VerificationMeta(
    'rowVersion',
  );
  @override
  late final GeneratedColumn<int> rowVersion = GeneratedColumn<int>(
    'row_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<int> archivedAt = GeneratedColumn<int>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    storeId,
    name,
    identification,
    address,
    phone,
    email,
    currencyCode,
    fractionDigits,
    balanceMinor,
    createdAt,
    updatedAt,
    rowVersion,
    archivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customer_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomerRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('identification')) {
      context.handle(
        _identificationMeta,
        identification.isAcceptableOrUnknown(
          data['identification']!,
          _identificationMeta,
        ),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('fraction_digits')) {
      context.handle(
        _fractionDigitsMeta,
        fractionDigits.isAcceptableOrUnknown(
          data['fraction_digits']!,
          _fractionDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fractionDigitsMeta);
    }
    if (data.containsKey('balance_minor')) {
      context.handle(
        _balanceMinorMeta,
        balanceMinor.isAcceptableOrUnknown(
          data['balance_minor']!,
          _balanceMinorMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('row_version')) {
      context.handle(
        _rowVersionMeta,
        rowVersion.isAcceptableOrUnknown(data['row_version']!, _rowVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_rowVersionMeta);
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomerRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomerRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      identification: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}identification'],
      ),
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      fractionDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fraction_digits'],
      )!,
      balanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_minor'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      rowVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_version'],
      )!,
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived_at'],
      ),
    );
  }

  @override
  $CustomerRecordsTable createAlias(String alias) {
    return $CustomerRecordsTable(attachedDatabase, alias);
  }
}

class CustomerRecord extends DataClass implements Insertable<CustomerRecord> {
  final String id;
  final String storeId;
  final String name;
  final String? identification;
  final String? address;
  final String? phone;
  final String? email;
  final String currencyCode;
  final int fractionDigits;
  final int balanceMinor;
  final int createdAt;
  final int updatedAt;
  final int rowVersion;
  final int? archivedAt;
  const CustomerRecord({
    required this.id,
    required this.storeId,
    required this.name,
    this.identification,
    this.address,
    this.phone,
    this.email,
    required this.currencyCode,
    required this.fractionDigits,
    required this.balanceMinor,
    required this.createdAt,
    required this.updatedAt,
    required this.rowVersion,
    this.archivedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['store_id'] = Variable<String>(storeId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || identification != null) {
      map['identification'] = Variable<String>(identification);
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    map['currency_code'] = Variable<String>(currencyCode);
    map['fraction_digits'] = Variable<int>(fractionDigits);
    map['balance_minor'] = Variable<int>(balanceMinor);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['row_version'] = Variable<int>(rowVersion);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(archivedAt);
    }
    return map;
  }

  CustomerRecordsCompanion toCompanion(bool nullToAbsent) {
    return CustomerRecordsCompanion(
      id: Value(id),
      storeId: Value(storeId),
      name: Value(name),
      identification: identification == null && nullToAbsent
          ? const Value.absent()
          : Value(identification),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      currencyCode: Value(currencyCode),
      fractionDigits: Value(fractionDigits),
      balanceMinor: Value(balanceMinor),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      rowVersion: Value(rowVersion),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
    );
  }

  factory CustomerRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomerRecord(
      id: serializer.fromJson<String>(json['id']),
      storeId: serializer.fromJson<String>(json['storeId']),
      name: serializer.fromJson<String>(json['name']),
      identification: serializer.fromJson<String?>(json['identification']),
      address: serializer.fromJson<String?>(json['address']),
      phone: serializer.fromJson<String?>(json['phone']),
      email: serializer.fromJson<String?>(json['email']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      fractionDigits: serializer.fromJson<int>(json['fractionDigits']),
      balanceMinor: serializer.fromJson<int>(json['balanceMinor']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      rowVersion: serializer.fromJson<int>(json['rowVersion']),
      archivedAt: serializer.fromJson<int?>(json['archivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'storeId': serializer.toJson<String>(storeId),
      'name': serializer.toJson<String>(name),
      'identification': serializer.toJson<String?>(identification),
      'address': serializer.toJson<String?>(address),
      'phone': serializer.toJson<String?>(phone),
      'email': serializer.toJson<String?>(email),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'fractionDigits': serializer.toJson<int>(fractionDigits),
      'balanceMinor': serializer.toJson<int>(balanceMinor),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'rowVersion': serializer.toJson<int>(rowVersion),
      'archivedAt': serializer.toJson<int?>(archivedAt),
    };
  }

  CustomerRecord copyWith({
    String? id,
    String? storeId,
    String? name,
    Value<String?> identification = const Value.absent(),
    Value<String?> address = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    Value<String?> email = const Value.absent(),
    String? currencyCode,
    int? fractionDigits,
    int? balanceMinor,
    int? createdAt,
    int? updatedAt,
    int? rowVersion,
    Value<int?> archivedAt = const Value.absent(),
  }) => CustomerRecord(
    id: id ?? this.id,
    storeId: storeId ?? this.storeId,
    name: name ?? this.name,
    identification: identification.present
        ? identification.value
        : this.identification,
    address: address.present ? address.value : this.address,
    phone: phone.present ? phone.value : this.phone,
    email: email.present ? email.value : this.email,
    currencyCode: currencyCode ?? this.currencyCode,
    fractionDigits: fractionDigits ?? this.fractionDigits,
    balanceMinor: balanceMinor ?? this.balanceMinor,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    rowVersion: rowVersion ?? this.rowVersion,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
  );
  CustomerRecord copyWithCompanion(CustomerRecordsCompanion data) {
    return CustomerRecord(
      id: data.id.present ? data.id.value : this.id,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      name: data.name.present ? data.name.value : this.name,
      identification: data.identification.present
          ? data.identification.value
          : this.identification,
      address: data.address.present ? data.address.value : this.address,
      phone: data.phone.present ? data.phone.value : this.phone,
      email: data.email.present ? data.email.value : this.email,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      fractionDigits: data.fractionDigits.present
          ? data.fractionDigits.value
          : this.fractionDigits,
      balanceMinor: data.balanceMinor.present
          ? data.balanceMinor.value
          : this.balanceMinor,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      rowVersion: data.rowVersion.present
          ? data.rowVersion.value
          : this.rowVersion,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomerRecord(')
          ..write('id: $id, ')
          ..write('storeId: $storeId, ')
          ..write('name: $name, ')
          ..write('identification: $identification, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('fractionDigits: $fractionDigits, ')
          ..write('balanceMinor: $balanceMinor, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('archivedAt: $archivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    storeId,
    name,
    identification,
    address,
    phone,
    email,
    currencyCode,
    fractionDigits,
    balanceMinor,
    createdAt,
    updatedAt,
    rowVersion,
    archivedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomerRecord &&
          other.id == this.id &&
          other.storeId == this.storeId &&
          other.name == this.name &&
          other.identification == this.identification &&
          other.address == this.address &&
          other.phone == this.phone &&
          other.email == this.email &&
          other.currencyCode == this.currencyCode &&
          other.fractionDigits == this.fractionDigits &&
          other.balanceMinor == this.balanceMinor &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.rowVersion == this.rowVersion &&
          other.archivedAt == this.archivedAt);
}

class CustomerRecordsCompanion extends UpdateCompanion<CustomerRecord> {
  final Value<String> id;
  final Value<String> storeId;
  final Value<String> name;
  final Value<String?> identification;
  final Value<String?> address;
  final Value<String?> phone;
  final Value<String?> email;
  final Value<String> currencyCode;
  final Value<int> fractionDigits;
  final Value<int> balanceMinor;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowVersion;
  final Value<int?> archivedAt;
  final Value<int> rowid;
  const CustomerRecordsCompanion({
    this.id = const Value.absent(),
    this.storeId = const Value.absent(),
    this.name = const Value.absent(),
    this.identification = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.fractionDigits = const Value.absent(),
    this.balanceMinor = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowVersion = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomerRecordsCompanion.insert({
    required String id,
    required String storeId,
    required String name,
    this.identification = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    required String currencyCode,
    required int fractionDigits,
    this.balanceMinor = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    required int rowVersion,
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       storeId = Value(storeId),
       name = Value(name),
       currencyCode = Value(currencyCode),
       fractionDigits = Value(fractionDigits),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       rowVersion = Value(rowVersion);
  static Insertable<CustomerRecord> custom({
    Expression<String>? id,
    Expression<String>? storeId,
    Expression<String>? name,
    Expression<String>? identification,
    Expression<String>? address,
    Expression<String>? phone,
    Expression<String>? email,
    Expression<String>? currencyCode,
    Expression<int>? fractionDigits,
    Expression<int>? balanceMinor,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowVersion,
    Expression<int>? archivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (storeId != null) 'store_id': storeId,
      if (name != null) 'name': name,
      if (identification != null) 'identification': identification,
      if (address != null) 'address': address,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (fractionDigits != null) 'fraction_digits': fractionDigits,
      if (balanceMinor != null) 'balance_minor': balanceMinor,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowVersion != null) 'row_version': rowVersion,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomerRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? storeId,
    Value<String>? name,
    Value<String?>? identification,
    Value<String?>? address,
    Value<String?>? phone,
    Value<String?>? email,
    Value<String>? currencyCode,
    Value<int>? fractionDigits,
    Value<int>? balanceMinor,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowVersion,
    Value<int?>? archivedAt,
    Value<int>? rowid,
  }) {
    return CustomerRecordsCompanion(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      identification: identification ?? this.identification,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      currencyCode: currencyCode ?? this.currencyCode,
      fractionDigits: fractionDigits ?? this.fractionDigits,
      balanceMinor: balanceMinor ?? this.balanceMinor,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowVersion: rowVersion ?? this.rowVersion,
      archivedAt: archivedAt ?? this.archivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (identification.present) {
      map['identification'] = Variable<String>(identification.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (fractionDigits.present) {
      map['fraction_digits'] = Variable<int>(fractionDigits.value);
    }
    if (balanceMinor.present) {
      map['balance_minor'] = Variable<int>(balanceMinor.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowVersion.present) {
      map['row_version'] = Variable<int>(rowVersion.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(archivedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomerRecordsCompanion(')
          ..write('id: $id, ')
          ..write('storeId: $storeId, ')
          ..write('name: $name, ')
          ..write('identification: $identification, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('fractionDigits: $fractionDigits, ')
          ..write('balanceMinor: $balanceMinor, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowVersion: $rowVersion, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SaleRecordsTable extends SaleRecords
    with TableInfo<$SaleRecordsTable, SaleRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SaleRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _draftVersionMeta = const VerificationMeta(
    'draftVersion',
  );
  @override
  late final GeneratedColumn<int> draftVersion = GeneratedColumn<int>(
    'draft_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES store_profiles (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finalizedAtMeta = const VerificationMeta(
    'finalizedAt',
  );
  @override
  late final GeneratedColumn<int> finalizedAt = GeneratedColumn<int>(
    'finalized_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packIdMeta = const VerificationMeta('packId');
  @override
  late final GeneratedColumn<String> packId = GeneratedColumn<String>(
    'pack_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packVersionMeta = const VerificationMeta(
    'packVersion',
  );
  @override
  late final GeneratedColumn<int> packVersion = GeneratedColumn<int>(
    'pack_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyFractionDigitsMeta =
      const VerificationMeta('currencyFractionDigits');
  @override
  late final GeneratedColumn<int> currencyFractionDigits = GeneratedColumn<int>(
    'currency_fraction_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderDiscountBasisPointsMeta =
      const VerificationMeta('orderDiscountBasisPoints');
  @override
  late final GeneratedColumn<int> orderDiscountBasisPoints =
      GeneratedColumn<int>(
        'order_discount_basis_points',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _subtotalMinorMeta = const VerificationMeta(
    'subtotalMinor',
  );
  @override
  late final GeneratedColumn<int> subtotalMinor = GeneratedColumn<int>(
    'subtotal_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineDiscountMinorMeta = const VerificationMeta(
    'lineDiscountMinor',
  );
  @override
  late final GeneratedColumn<int> lineDiscountMinor = GeneratedColumn<int>(
    'line_discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderDiscountMinorMeta =
      const VerificationMeta('orderDiscountMinor');
  @override
  late final GeneratedColumn<int> orderDiscountMinor = GeneratedColumn<int>(
    'order_discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promotionDiscountMinorMeta =
      const VerificationMeta('promotionDiscountMinor');
  @override
  late final GeneratedColumn<int> promotionDiscountMinor = GeneratedColumn<int>(
    'promotion_discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _includedTaxMinorMeta = const VerificationMeta(
    'includedTaxMinor',
  );
  @override
  late final GeneratedColumn<int> includedTaxMinor = GeneratedColumn<int>(
    'included_tax_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedTaxMinorMeta = const VerificationMeta(
    'addedTaxMinor',
  );
  @override
  late final GeneratedColumn<int> addedTaxMinor = GeneratedColumn<int>(
    'added_tax_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMinorMeta = const VerificationMeta(
    'totalMinor',
  );
  @override
  late final GeneratedColumn<int> totalMinor = GeneratedColumn<int>(
    'total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promotionIdMeta = const VerificationMeta(
    'promotionId',
  );
  @override
  late final GeneratedColumn<String> promotionId = GeneratedColumn<String>(
    'promotion_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _promotionNameMeta = const VerificationMeta(
    'promotionName',
  );
  @override
  late final GeneratedColumn<String> promotionName = GeneratedColumn<String>(
    'promotion_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _couponCodeMeta = const VerificationMeta(
    'couponCode',
  );
  @override
  late final GeneratedColumn<String> couponCode = GeneratedColumn<String>(
    'coupon_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES customer_records (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creditMinorMeta = const VerificationMeta(
    'creditMinor',
  );
  @override
  late final GeneratedColumn<int> creditMinor = GeneratedColumn<int>(
    'credit_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    draftId,
    draftVersion,
    storeId,
    deviceId,
    finalizedAt,
    packId,
    packVersion,
    currencyCode,
    currencyFractionDigits,
    orderDiscountBasisPoints,
    subtotalMinor,
    lineDiscountMinor,
    orderDiscountMinor,
    promotionDiscountMinor,
    includedTaxMinor,
    addedTaxMinor,
    totalMinor,
    promotionId,
    promotionName,
    couponCode,
    customerId,
    customerName,
    creditMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sale_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SaleRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('draft_version')) {
      context.handle(
        _draftVersionMeta,
        draftVersion.isAcceptableOrUnknown(
          data['draft_version']!,
          _draftVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_draftVersionMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('finalized_at')) {
      context.handle(
        _finalizedAtMeta,
        finalizedAt.isAcceptableOrUnknown(
          data['finalized_at']!,
          _finalizedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_finalizedAtMeta);
    }
    if (data.containsKey('pack_id')) {
      context.handle(
        _packIdMeta,
        packId.isAcceptableOrUnknown(data['pack_id']!, _packIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packIdMeta);
    }
    if (data.containsKey('pack_version')) {
      context.handle(
        _packVersionMeta,
        packVersion.isAcceptableOrUnknown(
          data['pack_version']!,
          _packVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_packVersionMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('currency_fraction_digits')) {
      context.handle(
        _currencyFractionDigitsMeta,
        currencyFractionDigits.isAcceptableOrUnknown(
          data['currency_fraction_digits']!,
          _currencyFractionDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyFractionDigitsMeta);
    }
    if (data.containsKey('order_discount_basis_points')) {
      context.handle(
        _orderDiscountBasisPointsMeta,
        orderDiscountBasisPoints.isAcceptableOrUnknown(
          data['order_discount_basis_points']!,
          _orderDiscountBasisPointsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderDiscountBasisPointsMeta);
    }
    if (data.containsKey('subtotal_minor')) {
      context.handle(
        _subtotalMinorMeta,
        subtotalMinor.isAcceptableOrUnknown(
          data['subtotal_minor']!,
          _subtotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subtotalMinorMeta);
    }
    if (data.containsKey('line_discount_minor')) {
      context.handle(
        _lineDiscountMinorMeta,
        lineDiscountMinor.isAcceptableOrUnknown(
          data['line_discount_minor']!,
          _lineDiscountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lineDiscountMinorMeta);
    }
    if (data.containsKey('order_discount_minor')) {
      context.handle(
        _orderDiscountMinorMeta,
        orderDiscountMinor.isAcceptableOrUnknown(
          data['order_discount_minor']!,
          _orderDiscountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderDiscountMinorMeta);
    }
    if (data.containsKey('promotion_discount_minor')) {
      context.handle(
        _promotionDiscountMinorMeta,
        promotionDiscountMinor.isAcceptableOrUnknown(
          data['promotion_discount_minor']!,
          _promotionDiscountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_promotionDiscountMinorMeta);
    }
    if (data.containsKey('included_tax_minor')) {
      context.handle(
        _includedTaxMinorMeta,
        includedTaxMinor.isAcceptableOrUnknown(
          data['included_tax_minor']!,
          _includedTaxMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_includedTaxMinorMeta);
    }
    if (data.containsKey('added_tax_minor')) {
      context.handle(
        _addedTaxMinorMeta,
        addedTaxMinor.isAcceptableOrUnknown(
          data['added_tax_minor']!,
          _addedTaxMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_addedTaxMinorMeta);
    }
    if (data.containsKey('total_minor')) {
      context.handle(
        _totalMinorMeta,
        totalMinor.isAcceptableOrUnknown(data['total_minor']!, _totalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMinorMeta);
    }
    if (data.containsKey('promotion_id')) {
      context.handle(
        _promotionIdMeta,
        promotionId.isAcceptableOrUnknown(
          data['promotion_id']!,
          _promotionIdMeta,
        ),
      );
    }
    if (data.containsKey('promotion_name')) {
      context.handle(
        _promotionNameMeta,
        promotionName.isAcceptableOrUnknown(
          data['promotion_name']!,
          _promotionNameMeta,
        ),
      );
    }
    if (data.containsKey('coupon_code')) {
      context.handle(
        _couponCodeMeta,
        couponCode.isAcceptableOrUnknown(data['coupon_code']!, _couponCodeMeta),
      );
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('credit_minor')) {
      context.handle(
        _creditMinorMeta,
        creditMinor.isAcceptableOrUnknown(
          data['credit_minor']!,
          _creditMinorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SaleRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SaleRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      draftVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}draft_version'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      finalizedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}finalized_at'],
      )!,
      packId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pack_id'],
      )!,
      packVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pack_version'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      currencyFractionDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}currency_fraction_digits'],
      )!,
      orderDiscountBasisPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_discount_basis_points'],
      )!,
      subtotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtotal_minor'],
      )!,
      lineDiscountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_discount_minor'],
      )!,
      orderDiscountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_discount_minor'],
      )!,
      promotionDiscountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}promotion_discount_minor'],
      )!,
      includedTaxMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}included_tax_minor'],
      )!,
      addedTaxMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_tax_minor'],
      )!,
      totalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_minor'],
      )!,
      promotionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promotion_id'],
      ),
      promotionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promotion_name'],
      ),
      couponCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coupon_code'],
      ),
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      ),
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      creditMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_minor'],
      ),
    );
  }

  @override
  $SaleRecordsTable createAlias(String alias) {
    return $SaleRecordsTable(attachedDatabase, alias);
  }
}

class SaleRecord extends DataClass implements Insertable<SaleRecord> {
  final String id;
  final String draftId;
  final int draftVersion;
  final String storeId;
  final String deviceId;
  final int finalizedAt;
  final String packId;
  final int packVersion;
  final String currencyCode;
  final int currencyFractionDigits;
  final int orderDiscountBasisPoints;
  final int subtotalMinor;
  final int lineDiscountMinor;
  final int orderDiscountMinor;
  final int promotionDiscountMinor;
  final int includedTaxMinor;
  final int addedTaxMinor;
  final int totalMinor;
  final String? promotionId;
  final String? promotionName;
  final String? couponCode;
  final String? customerId;
  final String? customerName;
  final int? creditMinor;
  const SaleRecord({
    required this.id,
    required this.draftId,
    required this.draftVersion,
    required this.storeId,
    required this.deviceId,
    required this.finalizedAt,
    required this.packId,
    required this.packVersion,
    required this.currencyCode,
    required this.currencyFractionDigits,
    required this.orderDiscountBasisPoints,
    required this.subtotalMinor,
    required this.lineDiscountMinor,
    required this.orderDiscountMinor,
    required this.promotionDiscountMinor,
    required this.includedTaxMinor,
    required this.addedTaxMinor,
    required this.totalMinor,
    this.promotionId,
    this.promotionName,
    this.couponCode,
    this.customerId,
    this.customerName,
    this.creditMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['draft_id'] = Variable<String>(draftId);
    map['draft_version'] = Variable<int>(draftVersion);
    map['store_id'] = Variable<String>(storeId);
    map['device_id'] = Variable<String>(deviceId);
    map['finalized_at'] = Variable<int>(finalizedAt);
    map['pack_id'] = Variable<String>(packId);
    map['pack_version'] = Variable<int>(packVersion);
    map['currency_code'] = Variable<String>(currencyCode);
    map['currency_fraction_digits'] = Variable<int>(currencyFractionDigits);
    map['order_discount_basis_points'] = Variable<int>(
      orderDiscountBasisPoints,
    );
    map['subtotal_minor'] = Variable<int>(subtotalMinor);
    map['line_discount_minor'] = Variable<int>(lineDiscountMinor);
    map['order_discount_minor'] = Variable<int>(orderDiscountMinor);
    map['promotion_discount_minor'] = Variable<int>(promotionDiscountMinor);
    map['included_tax_minor'] = Variable<int>(includedTaxMinor);
    map['added_tax_minor'] = Variable<int>(addedTaxMinor);
    map['total_minor'] = Variable<int>(totalMinor);
    if (!nullToAbsent || promotionId != null) {
      map['promotion_id'] = Variable<String>(promotionId);
    }
    if (!nullToAbsent || promotionName != null) {
      map['promotion_name'] = Variable<String>(promotionName);
    }
    if (!nullToAbsent || couponCode != null) {
      map['coupon_code'] = Variable<String>(couponCode);
    }
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<String>(customerId);
    }
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || creditMinor != null) {
      map['credit_minor'] = Variable<int>(creditMinor);
    }
    return map;
  }

  SaleRecordsCompanion toCompanion(bool nullToAbsent) {
    return SaleRecordsCompanion(
      id: Value(id),
      draftId: Value(draftId),
      draftVersion: Value(draftVersion),
      storeId: Value(storeId),
      deviceId: Value(deviceId),
      finalizedAt: Value(finalizedAt),
      packId: Value(packId),
      packVersion: Value(packVersion),
      currencyCode: Value(currencyCode),
      currencyFractionDigits: Value(currencyFractionDigits),
      orderDiscountBasisPoints: Value(orderDiscountBasisPoints),
      subtotalMinor: Value(subtotalMinor),
      lineDiscountMinor: Value(lineDiscountMinor),
      orderDiscountMinor: Value(orderDiscountMinor),
      promotionDiscountMinor: Value(promotionDiscountMinor),
      includedTaxMinor: Value(includedTaxMinor),
      addedTaxMinor: Value(addedTaxMinor),
      totalMinor: Value(totalMinor),
      promotionId: promotionId == null && nullToAbsent
          ? const Value.absent()
          : Value(promotionId),
      promotionName: promotionName == null && nullToAbsent
          ? const Value.absent()
          : Value(promotionName),
      couponCode: couponCode == null && nullToAbsent
          ? const Value.absent()
          : Value(couponCode),
      customerId: customerId == null && nullToAbsent
          ? const Value.absent()
          : Value(customerId),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      creditMinor: creditMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(creditMinor),
    );
  }

  factory SaleRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SaleRecord(
      id: serializer.fromJson<String>(json['id']),
      draftId: serializer.fromJson<String>(json['draftId']),
      draftVersion: serializer.fromJson<int>(json['draftVersion']),
      storeId: serializer.fromJson<String>(json['storeId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      finalizedAt: serializer.fromJson<int>(json['finalizedAt']),
      packId: serializer.fromJson<String>(json['packId']),
      packVersion: serializer.fromJson<int>(json['packVersion']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      currencyFractionDigits: serializer.fromJson<int>(
        json['currencyFractionDigits'],
      ),
      orderDiscountBasisPoints: serializer.fromJson<int>(
        json['orderDiscountBasisPoints'],
      ),
      subtotalMinor: serializer.fromJson<int>(json['subtotalMinor']),
      lineDiscountMinor: serializer.fromJson<int>(json['lineDiscountMinor']),
      orderDiscountMinor: serializer.fromJson<int>(json['orderDiscountMinor']),
      promotionDiscountMinor: serializer.fromJson<int>(
        json['promotionDiscountMinor'],
      ),
      includedTaxMinor: serializer.fromJson<int>(json['includedTaxMinor']),
      addedTaxMinor: serializer.fromJson<int>(json['addedTaxMinor']),
      totalMinor: serializer.fromJson<int>(json['totalMinor']),
      promotionId: serializer.fromJson<String?>(json['promotionId']),
      promotionName: serializer.fromJson<String?>(json['promotionName']),
      couponCode: serializer.fromJson<String?>(json['couponCode']),
      customerId: serializer.fromJson<String?>(json['customerId']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      creditMinor: serializer.fromJson<int?>(json['creditMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'draftId': serializer.toJson<String>(draftId),
      'draftVersion': serializer.toJson<int>(draftVersion),
      'storeId': serializer.toJson<String>(storeId),
      'deviceId': serializer.toJson<String>(deviceId),
      'finalizedAt': serializer.toJson<int>(finalizedAt),
      'packId': serializer.toJson<String>(packId),
      'packVersion': serializer.toJson<int>(packVersion),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'currencyFractionDigits': serializer.toJson<int>(currencyFractionDigits),
      'orderDiscountBasisPoints': serializer.toJson<int>(
        orderDiscountBasisPoints,
      ),
      'subtotalMinor': serializer.toJson<int>(subtotalMinor),
      'lineDiscountMinor': serializer.toJson<int>(lineDiscountMinor),
      'orderDiscountMinor': serializer.toJson<int>(orderDiscountMinor),
      'promotionDiscountMinor': serializer.toJson<int>(promotionDiscountMinor),
      'includedTaxMinor': serializer.toJson<int>(includedTaxMinor),
      'addedTaxMinor': serializer.toJson<int>(addedTaxMinor),
      'totalMinor': serializer.toJson<int>(totalMinor),
      'promotionId': serializer.toJson<String?>(promotionId),
      'promotionName': serializer.toJson<String?>(promotionName),
      'couponCode': serializer.toJson<String?>(couponCode),
      'customerId': serializer.toJson<String?>(customerId),
      'customerName': serializer.toJson<String?>(customerName),
      'creditMinor': serializer.toJson<int?>(creditMinor),
    };
  }

  SaleRecord copyWith({
    String? id,
    String? draftId,
    int? draftVersion,
    String? storeId,
    String? deviceId,
    int? finalizedAt,
    String? packId,
    int? packVersion,
    String? currencyCode,
    int? currencyFractionDigits,
    int? orderDiscountBasisPoints,
    int? subtotalMinor,
    int? lineDiscountMinor,
    int? orderDiscountMinor,
    int? promotionDiscountMinor,
    int? includedTaxMinor,
    int? addedTaxMinor,
    int? totalMinor,
    Value<String?> promotionId = const Value.absent(),
    Value<String?> promotionName = const Value.absent(),
    Value<String?> couponCode = const Value.absent(),
    Value<String?> customerId = const Value.absent(),
    Value<String?> customerName = const Value.absent(),
    Value<int?> creditMinor = const Value.absent(),
  }) => SaleRecord(
    id: id ?? this.id,
    draftId: draftId ?? this.draftId,
    draftVersion: draftVersion ?? this.draftVersion,
    storeId: storeId ?? this.storeId,
    deviceId: deviceId ?? this.deviceId,
    finalizedAt: finalizedAt ?? this.finalizedAt,
    packId: packId ?? this.packId,
    packVersion: packVersion ?? this.packVersion,
    currencyCode: currencyCode ?? this.currencyCode,
    currencyFractionDigits:
        currencyFractionDigits ?? this.currencyFractionDigits,
    orderDiscountBasisPoints:
        orderDiscountBasisPoints ?? this.orderDiscountBasisPoints,
    subtotalMinor: subtotalMinor ?? this.subtotalMinor,
    lineDiscountMinor: lineDiscountMinor ?? this.lineDiscountMinor,
    orderDiscountMinor: orderDiscountMinor ?? this.orderDiscountMinor,
    promotionDiscountMinor:
        promotionDiscountMinor ?? this.promotionDiscountMinor,
    includedTaxMinor: includedTaxMinor ?? this.includedTaxMinor,
    addedTaxMinor: addedTaxMinor ?? this.addedTaxMinor,
    totalMinor: totalMinor ?? this.totalMinor,
    promotionId: promotionId.present ? promotionId.value : this.promotionId,
    promotionName: promotionName.present
        ? promotionName.value
        : this.promotionName,
    couponCode: couponCode.present ? couponCode.value : this.couponCode,
    customerId: customerId.present ? customerId.value : this.customerId,
    customerName: customerName.present ? customerName.value : this.customerName,
    creditMinor: creditMinor.present ? creditMinor.value : this.creditMinor,
  );
  SaleRecord copyWithCompanion(SaleRecordsCompanion data) {
    return SaleRecord(
      id: data.id.present ? data.id.value : this.id,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      draftVersion: data.draftVersion.present
          ? data.draftVersion.value
          : this.draftVersion,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      finalizedAt: data.finalizedAt.present
          ? data.finalizedAt.value
          : this.finalizedAt,
      packId: data.packId.present ? data.packId.value : this.packId,
      packVersion: data.packVersion.present
          ? data.packVersion.value
          : this.packVersion,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      currencyFractionDigits: data.currencyFractionDigits.present
          ? data.currencyFractionDigits.value
          : this.currencyFractionDigits,
      orderDiscountBasisPoints: data.orderDiscountBasisPoints.present
          ? data.orderDiscountBasisPoints.value
          : this.orderDiscountBasisPoints,
      subtotalMinor: data.subtotalMinor.present
          ? data.subtotalMinor.value
          : this.subtotalMinor,
      lineDiscountMinor: data.lineDiscountMinor.present
          ? data.lineDiscountMinor.value
          : this.lineDiscountMinor,
      orderDiscountMinor: data.orderDiscountMinor.present
          ? data.orderDiscountMinor.value
          : this.orderDiscountMinor,
      promotionDiscountMinor: data.promotionDiscountMinor.present
          ? data.promotionDiscountMinor.value
          : this.promotionDiscountMinor,
      includedTaxMinor: data.includedTaxMinor.present
          ? data.includedTaxMinor.value
          : this.includedTaxMinor,
      addedTaxMinor: data.addedTaxMinor.present
          ? data.addedTaxMinor.value
          : this.addedTaxMinor,
      totalMinor: data.totalMinor.present
          ? data.totalMinor.value
          : this.totalMinor,
      promotionId: data.promotionId.present
          ? data.promotionId.value
          : this.promotionId,
      promotionName: data.promotionName.present
          ? data.promotionName.value
          : this.promotionName,
      couponCode: data.couponCode.present
          ? data.couponCode.value
          : this.couponCode,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      creditMinor: data.creditMinor.present
          ? data.creditMinor.value
          : this.creditMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SaleRecord(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('draftVersion: $draftVersion, ')
          ..write('storeId: $storeId, ')
          ..write('deviceId: $deviceId, ')
          ..write('finalizedAt: $finalizedAt, ')
          ..write('packId: $packId, ')
          ..write('packVersion: $packVersion, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('orderDiscountBasisPoints: $orderDiscountBasisPoints, ')
          ..write('subtotalMinor: $subtotalMinor, ')
          ..write('lineDiscountMinor: $lineDiscountMinor, ')
          ..write('orderDiscountMinor: $orderDiscountMinor, ')
          ..write('promotionDiscountMinor: $promotionDiscountMinor, ')
          ..write('includedTaxMinor: $includedTaxMinor, ')
          ..write('addedTaxMinor: $addedTaxMinor, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('promotionId: $promotionId, ')
          ..write('promotionName: $promotionName, ')
          ..write('couponCode: $couponCode, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('creditMinor: $creditMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    draftId,
    draftVersion,
    storeId,
    deviceId,
    finalizedAt,
    packId,
    packVersion,
    currencyCode,
    currencyFractionDigits,
    orderDiscountBasisPoints,
    subtotalMinor,
    lineDiscountMinor,
    orderDiscountMinor,
    promotionDiscountMinor,
    includedTaxMinor,
    addedTaxMinor,
    totalMinor,
    promotionId,
    promotionName,
    couponCode,
    customerId,
    customerName,
    creditMinor,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SaleRecord &&
          other.id == this.id &&
          other.draftId == this.draftId &&
          other.draftVersion == this.draftVersion &&
          other.storeId == this.storeId &&
          other.deviceId == this.deviceId &&
          other.finalizedAt == this.finalizedAt &&
          other.packId == this.packId &&
          other.packVersion == this.packVersion &&
          other.currencyCode == this.currencyCode &&
          other.currencyFractionDigits == this.currencyFractionDigits &&
          other.orderDiscountBasisPoints == this.orderDiscountBasisPoints &&
          other.subtotalMinor == this.subtotalMinor &&
          other.lineDiscountMinor == this.lineDiscountMinor &&
          other.orderDiscountMinor == this.orderDiscountMinor &&
          other.promotionDiscountMinor == this.promotionDiscountMinor &&
          other.includedTaxMinor == this.includedTaxMinor &&
          other.addedTaxMinor == this.addedTaxMinor &&
          other.totalMinor == this.totalMinor &&
          other.promotionId == this.promotionId &&
          other.promotionName == this.promotionName &&
          other.couponCode == this.couponCode &&
          other.customerId == this.customerId &&
          other.customerName == this.customerName &&
          other.creditMinor == this.creditMinor);
}

class SaleRecordsCompanion extends UpdateCompanion<SaleRecord> {
  final Value<String> id;
  final Value<String> draftId;
  final Value<int> draftVersion;
  final Value<String> storeId;
  final Value<String> deviceId;
  final Value<int> finalizedAt;
  final Value<String> packId;
  final Value<int> packVersion;
  final Value<String> currencyCode;
  final Value<int> currencyFractionDigits;
  final Value<int> orderDiscountBasisPoints;
  final Value<int> subtotalMinor;
  final Value<int> lineDiscountMinor;
  final Value<int> orderDiscountMinor;
  final Value<int> promotionDiscountMinor;
  final Value<int> includedTaxMinor;
  final Value<int> addedTaxMinor;
  final Value<int> totalMinor;
  final Value<String?> promotionId;
  final Value<String?> promotionName;
  final Value<String?> couponCode;
  final Value<String?> customerId;
  final Value<String?> customerName;
  final Value<int?> creditMinor;
  final Value<int> rowid;
  const SaleRecordsCompanion({
    this.id = const Value.absent(),
    this.draftId = const Value.absent(),
    this.draftVersion = const Value.absent(),
    this.storeId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.finalizedAt = const Value.absent(),
    this.packId = const Value.absent(),
    this.packVersion = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencyFractionDigits = const Value.absent(),
    this.orderDiscountBasisPoints = const Value.absent(),
    this.subtotalMinor = const Value.absent(),
    this.lineDiscountMinor = const Value.absent(),
    this.orderDiscountMinor = const Value.absent(),
    this.promotionDiscountMinor = const Value.absent(),
    this.includedTaxMinor = const Value.absent(),
    this.addedTaxMinor = const Value.absent(),
    this.totalMinor = const Value.absent(),
    this.promotionId = const Value.absent(),
    this.promotionName = const Value.absent(),
    this.couponCode = const Value.absent(),
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.creditMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SaleRecordsCompanion.insert({
    required String id,
    required String draftId,
    required int draftVersion,
    required String storeId,
    required String deviceId,
    required int finalizedAt,
    required String packId,
    required int packVersion,
    required String currencyCode,
    required int currencyFractionDigits,
    required int orderDiscountBasisPoints,
    required int subtotalMinor,
    required int lineDiscountMinor,
    required int orderDiscountMinor,
    required int promotionDiscountMinor,
    required int includedTaxMinor,
    required int addedTaxMinor,
    required int totalMinor,
    this.promotionId = const Value.absent(),
    this.promotionName = const Value.absent(),
    this.couponCode = const Value.absent(),
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.creditMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       draftId = Value(draftId),
       draftVersion = Value(draftVersion),
       storeId = Value(storeId),
       deviceId = Value(deviceId),
       finalizedAt = Value(finalizedAt),
       packId = Value(packId),
       packVersion = Value(packVersion),
       currencyCode = Value(currencyCode),
       currencyFractionDigits = Value(currencyFractionDigits),
       orderDiscountBasisPoints = Value(orderDiscountBasisPoints),
       subtotalMinor = Value(subtotalMinor),
       lineDiscountMinor = Value(lineDiscountMinor),
       orderDiscountMinor = Value(orderDiscountMinor),
       promotionDiscountMinor = Value(promotionDiscountMinor),
       includedTaxMinor = Value(includedTaxMinor),
       addedTaxMinor = Value(addedTaxMinor),
       totalMinor = Value(totalMinor);
  static Insertable<SaleRecord> custom({
    Expression<String>? id,
    Expression<String>? draftId,
    Expression<int>? draftVersion,
    Expression<String>? storeId,
    Expression<String>? deviceId,
    Expression<int>? finalizedAt,
    Expression<String>? packId,
    Expression<int>? packVersion,
    Expression<String>? currencyCode,
    Expression<int>? currencyFractionDigits,
    Expression<int>? orderDiscountBasisPoints,
    Expression<int>? subtotalMinor,
    Expression<int>? lineDiscountMinor,
    Expression<int>? orderDiscountMinor,
    Expression<int>? promotionDiscountMinor,
    Expression<int>? includedTaxMinor,
    Expression<int>? addedTaxMinor,
    Expression<int>? totalMinor,
    Expression<String>? promotionId,
    Expression<String>? promotionName,
    Expression<String>? couponCode,
    Expression<String>? customerId,
    Expression<String>? customerName,
    Expression<int>? creditMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (draftId != null) 'draft_id': draftId,
      if (draftVersion != null) 'draft_version': draftVersion,
      if (storeId != null) 'store_id': storeId,
      if (deviceId != null) 'device_id': deviceId,
      if (finalizedAt != null) 'finalized_at': finalizedAt,
      if (packId != null) 'pack_id': packId,
      if (packVersion != null) 'pack_version': packVersion,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (currencyFractionDigits != null)
        'currency_fraction_digits': currencyFractionDigits,
      if (orderDiscountBasisPoints != null)
        'order_discount_basis_points': orderDiscountBasisPoints,
      if (subtotalMinor != null) 'subtotal_minor': subtotalMinor,
      if (lineDiscountMinor != null) 'line_discount_minor': lineDiscountMinor,
      if (orderDiscountMinor != null)
        'order_discount_minor': orderDiscountMinor,
      if (promotionDiscountMinor != null)
        'promotion_discount_minor': promotionDiscountMinor,
      if (includedTaxMinor != null) 'included_tax_minor': includedTaxMinor,
      if (addedTaxMinor != null) 'added_tax_minor': addedTaxMinor,
      if (totalMinor != null) 'total_minor': totalMinor,
      if (promotionId != null) 'promotion_id': promotionId,
      if (promotionName != null) 'promotion_name': promotionName,
      if (couponCode != null) 'coupon_code': couponCode,
      if (customerId != null) 'customer_id': customerId,
      if (customerName != null) 'customer_name': customerName,
      if (creditMinor != null) 'credit_minor': creditMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SaleRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? draftId,
    Value<int>? draftVersion,
    Value<String>? storeId,
    Value<String>? deviceId,
    Value<int>? finalizedAt,
    Value<String>? packId,
    Value<int>? packVersion,
    Value<String>? currencyCode,
    Value<int>? currencyFractionDigits,
    Value<int>? orderDiscountBasisPoints,
    Value<int>? subtotalMinor,
    Value<int>? lineDiscountMinor,
    Value<int>? orderDiscountMinor,
    Value<int>? promotionDiscountMinor,
    Value<int>? includedTaxMinor,
    Value<int>? addedTaxMinor,
    Value<int>? totalMinor,
    Value<String?>? promotionId,
    Value<String?>? promotionName,
    Value<String?>? couponCode,
    Value<String?>? customerId,
    Value<String?>? customerName,
    Value<int?>? creditMinor,
    Value<int>? rowid,
  }) {
    return SaleRecordsCompanion(
      id: id ?? this.id,
      draftId: draftId ?? this.draftId,
      draftVersion: draftVersion ?? this.draftVersion,
      storeId: storeId ?? this.storeId,
      deviceId: deviceId ?? this.deviceId,
      finalizedAt: finalizedAt ?? this.finalizedAt,
      packId: packId ?? this.packId,
      packVersion: packVersion ?? this.packVersion,
      currencyCode: currencyCode ?? this.currencyCode,
      currencyFractionDigits:
          currencyFractionDigits ?? this.currencyFractionDigits,
      orderDiscountBasisPoints:
          orderDiscountBasisPoints ?? this.orderDiscountBasisPoints,
      subtotalMinor: subtotalMinor ?? this.subtotalMinor,
      lineDiscountMinor: lineDiscountMinor ?? this.lineDiscountMinor,
      orderDiscountMinor: orderDiscountMinor ?? this.orderDiscountMinor,
      promotionDiscountMinor:
          promotionDiscountMinor ?? this.promotionDiscountMinor,
      includedTaxMinor: includedTaxMinor ?? this.includedTaxMinor,
      addedTaxMinor: addedTaxMinor ?? this.addedTaxMinor,
      totalMinor: totalMinor ?? this.totalMinor,
      promotionId: promotionId ?? this.promotionId,
      promotionName: promotionName ?? this.promotionName,
      couponCode: couponCode ?? this.couponCode,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      creditMinor: creditMinor ?? this.creditMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (draftVersion.present) {
      map['draft_version'] = Variable<int>(draftVersion.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (finalizedAt.present) {
      map['finalized_at'] = Variable<int>(finalizedAt.value);
    }
    if (packId.present) {
      map['pack_id'] = Variable<String>(packId.value);
    }
    if (packVersion.present) {
      map['pack_version'] = Variable<int>(packVersion.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (currencyFractionDigits.present) {
      map['currency_fraction_digits'] = Variable<int>(
        currencyFractionDigits.value,
      );
    }
    if (orderDiscountBasisPoints.present) {
      map['order_discount_basis_points'] = Variable<int>(
        orderDiscountBasisPoints.value,
      );
    }
    if (subtotalMinor.present) {
      map['subtotal_minor'] = Variable<int>(subtotalMinor.value);
    }
    if (lineDiscountMinor.present) {
      map['line_discount_minor'] = Variable<int>(lineDiscountMinor.value);
    }
    if (orderDiscountMinor.present) {
      map['order_discount_minor'] = Variable<int>(orderDiscountMinor.value);
    }
    if (promotionDiscountMinor.present) {
      map['promotion_discount_minor'] = Variable<int>(
        promotionDiscountMinor.value,
      );
    }
    if (includedTaxMinor.present) {
      map['included_tax_minor'] = Variable<int>(includedTaxMinor.value);
    }
    if (addedTaxMinor.present) {
      map['added_tax_minor'] = Variable<int>(addedTaxMinor.value);
    }
    if (totalMinor.present) {
      map['total_minor'] = Variable<int>(totalMinor.value);
    }
    if (promotionId.present) {
      map['promotion_id'] = Variable<String>(promotionId.value);
    }
    if (promotionName.present) {
      map['promotion_name'] = Variable<String>(promotionName.value);
    }
    if (couponCode.present) {
      map['coupon_code'] = Variable<String>(couponCode.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (creditMinor.present) {
      map['credit_minor'] = Variable<int>(creditMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SaleRecordsCompanion(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('draftVersion: $draftVersion, ')
          ..write('storeId: $storeId, ')
          ..write('deviceId: $deviceId, ')
          ..write('finalizedAt: $finalizedAt, ')
          ..write('packId: $packId, ')
          ..write('packVersion: $packVersion, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyFractionDigits: $currencyFractionDigits, ')
          ..write('orderDiscountBasisPoints: $orderDiscountBasisPoints, ')
          ..write('subtotalMinor: $subtotalMinor, ')
          ..write('lineDiscountMinor: $lineDiscountMinor, ')
          ..write('orderDiscountMinor: $orderDiscountMinor, ')
          ..write('promotionDiscountMinor: $promotionDiscountMinor, ')
          ..write('includedTaxMinor: $includedTaxMinor, ')
          ..write('addedTaxMinor: $addedTaxMinor, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('promotionId: $promotionId, ')
          ..write('promotionName: $promotionName, ')
          ..write('couponCode: $couponCode, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('creditMinor: $creditMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SaleLineRecordsTable extends SaleLineRecords
    with TableInfo<$SaleLineRecordsTable, SaleLineRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SaleLineRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sale_records (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitCodeMeta = const VerificationMeta(
    'unitCode',
  );
  @override
  late final GeneratedColumn<String> unitCode = GeneratedColumn<String>(
    'unit_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitPriceMinorMeta = const VerificationMeta(
    'unitPriceMinor',
  );
  @override
  late final GeneratedColumn<int> unitPriceMinor = GeneratedColumn<int>(
    'unit_price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitCostMinorMeta = const VerificationMeta(
    'unitCostMinor',
  );
  @override
  late final GeneratedColumn<int> unitCostMinor = GeneratedColumn<int>(
    'unit_cost_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _grossMinorMeta = const VerificationMeta(
    'grossMinor',
  );
  @override
  late final GeneratedColumn<int> grossMinor = GeneratedColumn<int>(
    'gross_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineDiscountBasisPointsMeta =
      const VerificationMeta('lineDiscountBasisPoints');
  @override
  late final GeneratedColumn<int> lineDiscountBasisPoints =
      GeneratedColumn<int>(
        'line_discount_basis_points',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _lineDiscountMinorMeta = const VerificationMeta(
    'lineDiscountMinor',
  );
  @override
  late final GeneratedColumn<int> lineDiscountMinor = GeneratedColumn<int>(
    'line_discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderDiscountMinorMeta =
      const VerificationMeta('orderDiscountMinor');
  @override
  late final GeneratedColumn<int> orderDiscountMinor = GeneratedColumn<int>(
    'order_discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promotionDiscountMinorMeta =
      const VerificationMeta('promotionDiscountMinor');
  @override
  late final GeneratedColumn<int> promotionDiscountMinor = GeneratedColumn<int>(
    'promotion_discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taxIdMeta = const VerificationMeta('taxId');
  @override
  late final GeneratedColumn<String> taxId = GeneratedColumn<String>(
    'tax_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxNameMeta = const VerificationMeta(
    'taxName',
  );
  @override
  late final GeneratedColumn<String> taxName = GeneratedColumn<String>(
    'tax_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxModeMeta = const VerificationMeta(
    'taxMode',
  );
  @override
  late final GeneratedColumn<String> taxMode = GeneratedColumn<String>(
    'tax_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxRateBasisPointsMeta =
      const VerificationMeta('taxRateBasisPoints');
  @override
  late final GeneratedColumn<int> taxRateBasisPoints = GeneratedColumn<int>(
    'tax_rate_basis_points',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxMinorMeta = const VerificationMeta(
    'taxMinor',
  );
  @override
  late final GeneratedColumn<int> taxMinor = GeneratedColumn<int>(
    'tax_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMinorMeta = const VerificationMeta(
    'totalMinor',
  );
  @override
  late final GeneratedColumn<int> totalMinor = GeneratedColumn<int>(
    'total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    saleId,
    position,
    productId,
    name,
    categoryId,
    unitCode,
    quantity,
    unitPriceMinor,
    unitCostMinor,
    grossMinor,
    lineDiscountBasisPoints,
    lineDiscountMinor,
    orderDiscountMinor,
    promotionDiscountMinor,
    taxId,
    taxName,
    taxMode,
    taxRateBasisPoints,
    taxMinor,
    totalMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sale_line_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SaleLineRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sale_id')) {
      context.handle(
        _saleIdMeta,
        saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('unit_code')) {
      context.handle(
        _unitCodeMeta,
        unitCode.isAcceptableOrUnknown(data['unit_code']!, _unitCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_unitCodeMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('unit_price_minor')) {
      context.handle(
        _unitPriceMinorMeta,
        unitPriceMinor.isAcceptableOrUnknown(
          data['unit_price_minor']!,
          _unitPriceMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_unitPriceMinorMeta);
    }
    if (data.containsKey('unit_cost_minor')) {
      context.handle(
        _unitCostMinorMeta,
        unitCostMinor.isAcceptableOrUnknown(
          data['unit_cost_minor']!,
          _unitCostMinorMeta,
        ),
      );
    }
    if (data.containsKey('gross_minor')) {
      context.handle(
        _grossMinorMeta,
        grossMinor.isAcceptableOrUnknown(data['gross_minor']!, _grossMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_grossMinorMeta);
    }
    if (data.containsKey('line_discount_basis_points')) {
      context.handle(
        _lineDiscountBasisPointsMeta,
        lineDiscountBasisPoints.isAcceptableOrUnknown(
          data['line_discount_basis_points']!,
          _lineDiscountBasisPointsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lineDiscountBasisPointsMeta);
    }
    if (data.containsKey('line_discount_minor')) {
      context.handle(
        _lineDiscountMinorMeta,
        lineDiscountMinor.isAcceptableOrUnknown(
          data['line_discount_minor']!,
          _lineDiscountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lineDiscountMinorMeta);
    }
    if (data.containsKey('order_discount_minor')) {
      context.handle(
        _orderDiscountMinorMeta,
        orderDiscountMinor.isAcceptableOrUnknown(
          data['order_discount_minor']!,
          _orderDiscountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderDiscountMinorMeta);
    }
    if (data.containsKey('promotion_discount_minor')) {
      context.handle(
        _promotionDiscountMinorMeta,
        promotionDiscountMinor.isAcceptableOrUnknown(
          data['promotion_discount_minor']!,
          _promotionDiscountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_promotionDiscountMinorMeta);
    }
    if (data.containsKey('tax_id')) {
      context.handle(
        _taxIdMeta,
        taxId.isAcceptableOrUnknown(data['tax_id']!, _taxIdMeta),
      );
    }
    if (data.containsKey('tax_name')) {
      context.handle(
        _taxNameMeta,
        taxName.isAcceptableOrUnknown(data['tax_name']!, _taxNameMeta),
      );
    }
    if (data.containsKey('tax_mode')) {
      context.handle(
        _taxModeMeta,
        taxMode.isAcceptableOrUnknown(data['tax_mode']!, _taxModeMeta),
      );
    }
    if (data.containsKey('tax_rate_basis_points')) {
      context.handle(
        _taxRateBasisPointsMeta,
        taxRateBasisPoints.isAcceptableOrUnknown(
          data['tax_rate_basis_points']!,
          _taxRateBasisPointsMeta,
        ),
      );
    }
    if (data.containsKey('tax_minor')) {
      context.handle(
        _taxMinorMeta,
        taxMinor.isAcceptableOrUnknown(data['tax_minor']!, _taxMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_taxMinorMeta);
    }
    if (data.containsKey('total_minor')) {
      context.handle(
        _totalMinorMeta,
        totalMinor.isAcceptableOrUnknown(data['total_minor']!, _totalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMinorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {saleId, position};
  @override
  SaleLineRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SaleLineRecord(
      saleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      unitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_code'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      )!,
      unitPriceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_price_minor'],
      )!,
      unitCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_cost_minor'],
      ),
      grossMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gross_minor'],
      )!,
      lineDiscountBasisPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_discount_basis_points'],
      )!,
      lineDiscountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_discount_minor'],
      )!,
      orderDiscountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_discount_minor'],
      )!,
      promotionDiscountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}promotion_discount_minor'],
      )!,
      taxId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tax_id'],
      ),
      taxName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tax_name'],
      ),
      taxMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tax_mode'],
      ),
      taxRateBasisPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_rate_basis_points'],
      ),
      taxMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_minor'],
      )!,
      totalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_minor'],
      )!,
    );
  }

  @override
  $SaleLineRecordsTable createAlias(String alias) {
    return $SaleLineRecordsTable(attachedDatabase, alias);
  }
}

class SaleLineRecord extends DataClass implements Insertable<SaleLineRecord> {
  final String saleId;
  final int position;
  final String productId;
  final String name;
  final String? categoryId;
  final String unitCode;
  final int quantity;
  final int unitPriceMinor;
  final int? unitCostMinor;
  final int grossMinor;
  final int lineDiscountBasisPoints;
  final int lineDiscountMinor;
  final int orderDiscountMinor;
  final int promotionDiscountMinor;
  final String? taxId;
  final String? taxName;
  final String? taxMode;
  final int? taxRateBasisPoints;
  final int taxMinor;
  final int totalMinor;
  const SaleLineRecord({
    required this.saleId,
    required this.position,
    required this.productId,
    required this.name,
    this.categoryId,
    required this.unitCode,
    required this.quantity,
    required this.unitPriceMinor,
    this.unitCostMinor,
    required this.grossMinor,
    required this.lineDiscountBasisPoints,
    required this.lineDiscountMinor,
    required this.orderDiscountMinor,
    required this.promotionDiscountMinor,
    this.taxId,
    this.taxName,
    this.taxMode,
    this.taxRateBasisPoints,
    required this.taxMinor,
    required this.totalMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sale_id'] = Variable<String>(saleId);
    map['position'] = Variable<int>(position);
    map['product_id'] = Variable<String>(productId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['unit_code'] = Variable<String>(unitCode);
    map['quantity'] = Variable<int>(quantity);
    map['unit_price_minor'] = Variable<int>(unitPriceMinor);
    if (!nullToAbsent || unitCostMinor != null) {
      map['unit_cost_minor'] = Variable<int>(unitCostMinor);
    }
    map['gross_minor'] = Variable<int>(grossMinor);
    map['line_discount_basis_points'] = Variable<int>(lineDiscountBasisPoints);
    map['line_discount_minor'] = Variable<int>(lineDiscountMinor);
    map['order_discount_minor'] = Variable<int>(orderDiscountMinor);
    map['promotion_discount_minor'] = Variable<int>(promotionDiscountMinor);
    if (!nullToAbsent || taxId != null) {
      map['tax_id'] = Variable<String>(taxId);
    }
    if (!nullToAbsent || taxName != null) {
      map['tax_name'] = Variable<String>(taxName);
    }
    if (!nullToAbsent || taxMode != null) {
      map['tax_mode'] = Variable<String>(taxMode);
    }
    if (!nullToAbsent || taxRateBasisPoints != null) {
      map['tax_rate_basis_points'] = Variable<int>(taxRateBasisPoints);
    }
    map['tax_minor'] = Variable<int>(taxMinor);
    map['total_minor'] = Variable<int>(totalMinor);
    return map;
  }

  SaleLineRecordsCompanion toCompanion(bool nullToAbsent) {
    return SaleLineRecordsCompanion(
      saleId: Value(saleId),
      position: Value(position),
      productId: Value(productId),
      name: Value(name),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      unitCode: Value(unitCode),
      quantity: Value(quantity),
      unitPriceMinor: Value(unitPriceMinor),
      unitCostMinor: unitCostMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(unitCostMinor),
      grossMinor: Value(grossMinor),
      lineDiscountBasisPoints: Value(lineDiscountBasisPoints),
      lineDiscountMinor: Value(lineDiscountMinor),
      orderDiscountMinor: Value(orderDiscountMinor),
      promotionDiscountMinor: Value(promotionDiscountMinor),
      taxId: taxId == null && nullToAbsent
          ? const Value.absent()
          : Value(taxId),
      taxName: taxName == null && nullToAbsent
          ? const Value.absent()
          : Value(taxName),
      taxMode: taxMode == null && nullToAbsent
          ? const Value.absent()
          : Value(taxMode),
      taxRateBasisPoints: taxRateBasisPoints == null && nullToAbsent
          ? const Value.absent()
          : Value(taxRateBasisPoints),
      taxMinor: Value(taxMinor),
      totalMinor: Value(totalMinor),
    );
  }

  factory SaleLineRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SaleLineRecord(
      saleId: serializer.fromJson<String>(json['saleId']),
      position: serializer.fromJson<int>(json['position']),
      productId: serializer.fromJson<String>(json['productId']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      unitCode: serializer.fromJson<String>(json['unitCode']),
      quantity: serializer.fromJson<int>(json['quantity']),
      unitPriceMinor: serializer.fromJson<int>(json['unitPriceMinor']),
      unitCostMinor: serializer.fromJson<int?>(json['unitCostMinor']),
      grossMinor: serializer.fromJson<int>(json['grossMinor']),
      lineDiscountBasisPoints: serializer.fromJson<int>(
        json['lineDiscountBasisPoints'],
      ),
      lineDiscountMinor: serializer.fromJson<int>(json['lineDiscountMinor']),
      orderDiscountMinor: serializer.fromJson<int>(json['orderDiscountMinor']),
      promotionDiscountMinor: serializer.fromJson<int>(
        json['promotionDiscountMinor'],
      ),
      taxId: serializer.fromJson<String?>(json['taxId']),
      taxName: serializer.fromJson<String?>(json['taxName']),
      taxMode: serializer.fromJson<String?>(json['taxMode']),
      taxRateBasisPoints: serializer.fromJson<int?>(json['taxRateBasisPoints']),
      taxMinor: serializer.fromJson<int>(json['taxMinor']),
      totalMinor: serializer.fromJson<int>(json['totalMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'saleId': serializer.toJson<String>(saleId),
      'position': serializer.toJson<int>(position),
      'productId': serializer.toJson<String>(productId),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String?>(categoryId),
      'unitCode': serializer.toJson<String>(unitCode),
      'quantity': serializer.toJson<int>(quantity),
      'unitPriceMinor': serializer.toJson<int>(unitPriceMinor),
      'unitCostMinor': serializer.toJson<int?>(unitCostMinor),
      'grossMinor': serializer.toJson<int>(grossMinor),
      'lineDiscountBasisPoints': serializer.toJson<int>(
        lineDiscountBasisPoints,
      ),
      'lineDiscountMinor': serializer.toJson<int>(lineDiscountMinor),
      'orderDiscountMinor': serializer.toJson<int>(orderDiscountMinor),
      'promotionDiscountMinor': serializer.toJson<int>(promotionDiscountMinor),
      'taxId': serializer.toJson<String?>(taxId),
      'taxName': serializer.toJson<String?>(taxName),
      'taxMode': serializer.toJson<String?>(taxMode),
      'taxRateBasisPoints': serializer.toJson<int?>(taxRateBasisPoints),
      'taxMinor': serializer.toJson<int>(taxMinor),
      'totalMinor': serializer.toJson<int>(totalMinor),
    };
  }

  SaleLineRecord copyWith({
    String? saleId,
    int? position,
    String? productId,
    String? name,
    Value<String?> categoryId = const Value.absent(),
    String? unitCode,
    int? quantity,
    int? unitPriceMinor,
    Value<int?> unitCostMinor = const Value.absent(),
    int? grossMinor,
    int? lineDiscountBasisPoints,
    int? lineDiscountMinor,
    int? orderDiscountMinor,
    int? promotionDiscountMinor,
    Value<String?> taxId = const Value.absent(),
    Value<String?> taxName = const Value.absent(),
    Value<String?> taxMode = const Value.absent(),
    Value<int?> taxRateBasisPoints = const Value.absent(),
    int? taxMinor,
    int? totalMinor,
  }) => SaleLineRecord(
    saleId: saleId ?? this.saleId,
    position: position ?? this.position,
    productId: productId ?? this.productId,
    name: name ?? this.name,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    unitCode: unitCode ?? this.unitCode,
    quantity: quantity ?? this.quantity,
    unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
    unitCostMinor: unitCostMinor.present
        ? unitCostMinor.value
        : this.unitCostMinor,
    grossMinor: grossMinor ?? this.grossMinor,
    lineDiscountBasisPoints:
        lineDiscountBasisPoints ?? this.lineDiscountBasisPoints,
    lineDiscountMinor: lineDiscountMinor ?? this.lineDiscountMinor,
    orderDiscountMinor: orderDiscountMinor ?? this.orderDiscountMinor,
    promotionDiscountMinor:
        promotionDiscountMinor ?? this.promotionDiscountMinor,
    taxId: taxId.present ? taxId.value : this.taxId,
    taxName: taxName.present ? taxName.value : this.taxName,
    taxMode: taxMode.present ? taxMode.value : this.taxMode,
    taxRateBasisPoints: taxRateBasisPoints.present
        ? taxRateBasisPoints.value
        : this.taxRateBasisPoints,
    taxMinor: taxMinor ?? this.taxMinor,
    totalMinor: totalMinor ?? this.totalMinor,
  );
  SaleLineRecord copyWithCompanion(SaleLineRecordsCompanion data) {
    return SaleLineRecord(
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      position: data.position.present ? data.position.value : this.position,
      productId: data.productId.present ? data.productId.value : this.productId,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      unitCode: data.unitCode.present ? data.unitCode.value : this.unitCode,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      unitPriceMinor: data.unitPriceMinor.present
          ? data.unitPriceMinor.value
          : this.unitPriceMinor,
      unitCostMinor: data.unitCostMinor.present
          ? data.unitCostMinor.value
          : this.unitCostMinor,
      grossMinor: data.grossMinor.present
          ? data.grossMinor.value
          : this.grossMinor,
      lineDiscountBasisPoints: data.lineDiscountBasisPoints.present
          ? data.lineDiscountBasisPoints.value
          : this.lineDiscountBasisPoints,
      lineDiscountMinor: data.lineDiscountMinor.present
          ? data.lineDiscountMinor.value
          : this.lineDiscountMinor,
      orderDiscountMinor: data.orderDiscountMinor.present
          ? data.orderDiscountMinor.value
          : this.orderDiscountMinor,
      promotionDiscountMinor: data.promotionDiscountMinor.present
          ? data.promotionDiscountMinor.value
          : this.promotionDiscountMinor,
      taxId: data.taxId.present ? data.taxId.value : this.taxId,
      taxName: data.taxName.present ? data.taxName.value : this.taxName,
      taxMode: data.taxMode.present ? data.taxMode.value : this.taxMode,
      taxRateBasisPoints: data.taxRateBasisPoints.present
          ? data.taxRateBasisPoints.value
          : this.taxRateBasisPoints,
      taxMinor: data.taxMinor.present ? data.taxMinor.value : this.taxMinor,
      totalMinor: data.totalMinor.present
          ? data.totalMinor.value
          : this.totalMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SaleLineRecord(')
          ..write('saleId: $saleId, ')
          ..write('position: $position, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('unitCode: $unitCode, ')
          ..write('quantity: $quantity, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('unitCostMinor: $unitCostMinor, ')
          ..write('grossMinor: $grossMinor, ')
          ..write('lineDiscountBasisPoints: $lineDiscountBasisPoints, ')
          ..write('lineDiscountMinor: $lineDiscountMinor, ')
          ..write('orderDiscountMinor: $orderDiscountMinor, ')
          ..write('promotionDiscountMinor: $promotionDiscountMinor, ')
          ..write('taxId: $taxId, ')
          ..write('taxName: $taxName, ')
          ..write('taxMode: $taxMode, ')
          ..write('taxRateBasisPoints: $taxRateBasisPoints, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('totalMinor: $totalMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    saleId,
    position,
    productId,
    name,
    categoryId,
    unitCode,
    quantity,
    unitPriceMinor,
    unitCostMinor,
    grossMinor,
    lineDiscountBasisPoints,
    lineDiscountMinor,
    orderDiscountMinor,
    promotionDiscountMinor,
    taxId,
    taxName,
    taxMode,
    taxRateBasisPoints,
    taxMinor,
    totalMinor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SaleLineRecord &&
          other.saleId == this.saleId &&
          other.position == this.position &&
          other.productId == this.productId &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.unitCode == this.unitCode &&
          other.quantity == this.quantity &&
          other.unitPriceMinor == this.unitPriceMinor &&
          other.unitCostMinor == this.unitCostMinor &&
          other.grossMinor == this.grossMinor &&
          other.lineDiscountBasisPoints == this.lineDiscountBasisPoints &&
          other.lineDiscountMinor == this.lineDiscountMinor &&
          other.orderDiscountMinor == this.orderDiscountMinor &&
          other.promotionDiscountMinor == this.promotionDiscountMinor &&
          other.taxId == this.taxId &&
          other.taxName == this.taxName &&
          other.taxMode == this.taxMode &&
          other.taxRateBasisPoints == this.taxRateBasisPoints &&
          other.taxMinor == this.taxMinor &&
          other.totalMinor == this.totalMinor);
}

class SaleLineRecordsCompanion extends UpdateCompanion<SaleLineRecord> {
  final Value<String> saleId;
  final Value<int> position;
  final Value<String> productId;
  final Value<String> name;
  final Value<String?> categoryId;
  final Value<String> unitCode;
  final Value<int> quantity;
  final Value<int> unitPriceMinor;
  final Value<int?> unitCostMinor;
  final Value<int> grossMinor;
  final Value<int> lineDiscountBasisPoints;
  final Value<int> lineDiscountMinor;
  final Value<int> orderDiscountMinor;
  final Value<int> promotionDiscountMinor;
  final Value<String?> taxId;
  final Value<String?> taxName;
  final Value<String?> taxMode;
  final Value<int?> taxRateBasisPoints;
  final Value<int> taxMinor;
  final Value<int> totalMinor;
  final Value<int> rowid;
  const SaleLineRecordsCompanion({
    this.saleId = const Value.absent(),
    this.position = const Value.absent(),
    this.productId = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.unitCode = const Value.absent(),
    this.quantity = const Value.absent(),
    this.unitPriceMinor = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
    this.grossMinor = const Value.absent(),
    this.lineDiscountBasisPoints = const Value.absent(),
    this.lineDiscountMinor = const Value.absent(),
    this.orderDiscountMinor = const Value.absent(),
    this.promotionDiscountMinor = const Value.absent(),
    this.taxId = const Value.absent(),
    this.taxName = const Value.absent(),
    this.taxMode = const Value.absent(),
    this.taxRateBasisPoints = const Value.absent(),
    this.taxMinor = const Value.absent(),
    this.totalMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SaleLineRecordsCompanion.insert({
    required String saleId,
    required int position,
    required String productId,
    required String name,
    this.categoryId = const Value.absent(),
    required String unitCode,
    required int quantity,
    required int unitPriceMinor,
    this.unitCostMinor = const Value.absent(),
    required int grossMinor,
    required int lineDiscountBasisPoints,
    required int lineDiscountMinor,
    required int orderDiscountMinor,
    required int promotionDiscountMinor,
    this.taxId = const Value.absent(),
    this.taxName = const Value.absent(),
    this.taxMode = const Value.absent(),
    this.taxRateBasisPoints = const Value.absent(),
    required int taxMinor,
    required int totalMinor,
    this.rowid = const Value.absent(),
  }) : saleId = Value(saleId),
       position = Value(position),
       productId = Value(productId),
       name = Value(name),
       unitCode = Value(unitCode),
       quantity = Value(quantity),
       unitPriceMinor = Value(unitPriceMinor),
       grossMinor = Value(grossMinor),
       lineDiscountBasisPoints = Value(lineDiscountBasisPoints),
       lineDiscountMinor = Value(lineDiscountMinor),
       orderDiscountMinor = Value(orderDiscountMinor),
       promotionDiscountMinor = Value(promotionDiscountMinor),
       taxMinor = Value(taxMinor),
       totalMinor = Value(totalMinor);
  static Insertable<SaleLineRecord> custom({
    Expression<String>? saleId,
    Expression<int>? position,
    Expression<String>? productId,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<String>? unitCode,
    Expression<int>? quantity,
    Expression<int>? unitPriceMinor,
    Expression<int>? unitCostMinor,
    Expression<int>? grossMinor,
    Expression<int>? lineDiscountBasisPoints,
    Expression<int>? lineDiscountMinor,
    Expression<int>? orderDiscountMinor,
    Expression<int>? promotionDiscountMinor,
    Expression<String>? taxId,
    Expression<String>? taxName,
    Expression<String>? taxMode,
    Expression<int>? taxRateBasisPoints,
    Expression<int>? taxMinor,
    Expression<int>? totalMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (saleId != null) 'sale_id': saleId,
      if (position != null) 'position': position,
      if (productId != null) 'product_id': productId,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (unitCode != null) 'unit_code': unitCode,
      if (quantity != null) 'quantity': quantity,
      if (unitPriceMinor != null) 'unit_price_minor': unitPriceMinor,
      if (unitCostMinor != null) 'unit_cost_minor': unitCostMinor,
      if (grossMinor != null) 'gross_minor': grossMinor,
      if (lineDiscountBasisPoints != null)
        'line_discount_basis_points': lineDiscountBasisPoints,
      if (lineDiscountMinor != null) 'line_discount_minor': lineDiscountMinor,
      if (orderDiscountMinor != null)
        'order_discount_minor': orderDiscountMinor,
      if (promotionDiscountMinor != null)
        'promotion_discount_minor': promotionDiscountMinor,
      if (taxId != null) 'tax_id': taxId,
      if (taxName != null) 'tax_name': taxName,
      if (taxMode != null) 'tax_mode': taxMode,
      if (taxRateBasisPoints != null)
        'tax_rate_basis_points': taxRateBasisPoints,
      if (taxMinor != null) 'tax_minor': taxMinor,
      if (totalMinor != null) 'total_minor': totalMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SaleLineRecordsCompanion copyWith({
    Value<String>? saleId,
    Value<int>? position,
    Value<String>? productId,
    Value<String>? name,
    Value<String?>? categoryId,
    Value<String>? unitCode,
    Value<int>? quantity,
    Value<int>? unitPriceMinor,
    Value<int?>? unitCostMinor,
    Value<int>? grossMinor,
    Value<int>? lineDiscountBasisPoints,
    Value<int>? lineDiscountMinor,
    Value<int>? orderDiscountMinor,
    Value<int>? promotionDiscountMinor,
    Value<String?>? taxId,
    Value<String?>? taxName,
    Value<String?>? taxMode,
    Value<int?>? taxRateBasisPoints,
    Value<int>? taxMinor,
    Value<int>? totalMinor,
    Value<int>? rowid,
  }) {
    return SaleLineRecordsCompanion(
      saleId: saleId ?? this.saleId,
      position: position ?? this.position,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      unitCode: unitCode ?? this.unitCode,
      quantity: quantity ?? this.quantity,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      unitCostMinor: unitCostMinor ?? this.unitCostMinor,
      grossMinor: grossMinor ?? this.grossMinor,
      lineDiscountBasisPoints:
          lineDiscountBasisPoints ?? this.lineDiscountBasisPoints,
      lineDiscountMinor: lineDiscountMinor ?? this.lineDiscountMinor,
      orderDiscountMinor: orderDiscountMinor ?? this.orderDiscountMinor,
      promotionDiscountMinor:
          promotionDiscountMinor ?? this.promotionDiscountMinor,
      taxId: taxId ?? this.taxId,
      taxName: taxName ?? this.taxName,
      taxMode: taxMode ?? this.taxMode,
      taxRateBasisPoints: taxRateBasisPoints ?? this.taxRateBasisPoints,
      taxMinor: taxMinor ?? this.taxMinor,
      totalMinor: totalMinor ?? this.totalMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (unitCode.present) {
      map['unit_code'] = Variable<String>(unitCode.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (unitPriceMinor.present) {
      map['unit_price_minor'] = Variable<int>(unitPriceMinor.value);
    }
    if (unitCostMinor.present) {
      map['unit_cost_minor'] = Variable<int>(unitCostMinor.value);
    }
    if (grossMinor.present) {
      map['gross_minor'] = Variable<int>(grossMinor.value);
    }
    if (lineDiscountBasisPoints.present) {
      map['line_discount_basis_points'] = Variable<int>(
        lineDiscountBasisPoints.value,
      );
    }
    if (lineDiscountMinor.present) {
      map['line_discount_minor'] = Variable<int>(lineDiscountMinor.value);
    }
    if (orderDiscountMinor.present) {
      map['order_discount_minor'] = Variable<int>(orderDiscountMinor.value);
    }
    if (promotionDiscountMinor.present) {
      map['promotion_discount_minor'] = Variable<int>(
        promotionDiscountMinor.value,
      );
    }
    if (taxId.present) {
      map['tax_id'] = Variable<String>(taxId.value);
    }
    if (taxName.present) {
      map['tax_name'] = Variable<String>(taxName.value);
    }
    if (taxMode.present) {
      map['tax_mode'] = Variable<String>(taxMode.value);
    }
    if (taxRateBasisPoints.present) {
      map['tax_rate_basis_points'] = Variable<int>(taxRateBasisPoints.value);
    }
    if (taxMinor.present) {
      map['tax_minor'] = Variable<int>(taxMinor.value);
    }
    if (totalMinor.present) {
      map['total_minor'] = Variable<int>(totalMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SaleLineRecordsCompanion(')
          ..write('saleId: $saleId, ')
          ..write('position: $position, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('unitCode: $unitCode, ')
          ..write('quantity: $quantity, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('unitCostMinor: $unitCostMinor, ')
          ..write('grossMinor: $grossMinor, ')
          ..write('lineDiscountBasisPoints: $lineDiscountBasisPoints, ')
          ..write('lineDiscountMinor: $lineDiscountMinor, ')
          ..write('orderDiscountMinor: $orderDiscountMinor, ')
          ..write('promotionDiscountMinor: $promotionDiscountMinor, ')
          ..write('taxId: $taxId, ')
          ..write('taxName: $taxName, ')
          ..write('taxMode: $taxMode, ')
          ..write('taxRateBasisPoints: $taxRateBasisPoints, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SalePaymentRecordsTable extends SalePaymentRecords
    with TableInfo<$SalePaymentRecordsTable, SalePaymentRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SalePaymentRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sale_records (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appliedMinorMeta = const VerificationMeta(
    'appliedMinor',
  );
  @override
  late final GeneratedColumn<int> appliedMinor = GeneratedColumn<int>(
    'applied_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedMinorMeta = const VerificationMeta(
    'receivedMinor',
  );
  @override
  late final GeneratedColumn<int> receivedMinor = GeneratedColumn<int>(
    'received_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _changeMinorMeta = const VerificationMeta(
    'changeMinor',
  );
  @override
  late final GeneratedColumn<int> changeMinor = GeneratedColumn<int>(
    'change_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    saleId,
    position,
    kind,
    appliedMinor,
    receivedMinor,
    changeMinor,
    reference,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sale_payment_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SalePaymentRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sale_id')) {
      context.handle(
        _saleIdMeta,
        saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('applied_minor')) {
      context.handle(
        _appliedMinorMeta,
        appliedMinor.isAcceptableOrUnknown(
          data['applied_minor']!,
          _appliedMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_appliedMinorMeta);
    }
    if (data.containsKey('received_minor')) {
      context.handle(
        _receivedMinorMeta,
        receivedMinor.isAcceptableOrUnknown(
          data['received_minor']!,
          _receivedMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_receivedMinorMeta);
    }
    if (data.containsKey('change_minor')) {
      context.handle(
        _changeMinorMeta,
        changeMinor.isAcceptableOrUnknown(
          data['change_minor']!,
          _changeMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_changeMinorMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {saleId, position};
  @override
  SalePaymentRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SalePaymentRecord(
      saleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      appliedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}applied_minor'],
      )!,
      receivedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_minor'],
      )!,
      changeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}change_minor'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      ),
    );
  }

  @override
  $SalePaymentRecordsTable createAlias(String alias) {
    return $SalePaymentRecordsTable(attachedDatabase, alias);
  }
}

class SalePaymentRecord extends DataClass
    implements Insertable<SalePaymentRecord> {
  final String saleId;
  final int position;
  final String kind;
  final int appliedMinor;
  final int receivedMinor;
  final int changeMinor;
  final String? reference;
  const SalePaymentRecord({
    required this.saleId,
    required this.position,
    required this.kind,
    required this.appliedMinor,
    required this.receivedMinor,
    required this.changeMinor,
    this.reference,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sale_id'] = Variable<String>(saleId);
    map['position'] = Variable<int>(position);
    map['kind'] = Variable<String>(kind);
    map['applied_minor'] = Variable<int>(appliedMinor);
    map['received_minor'] = Variable<int>(receivedMinor);
    map['change_minor'] = Variable<int>(changeMinor);
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    return map;
  }

  SalePaymentRecordsCompanion toCompanion(bool nullToAbsent) {
    return SalePaymentRecordsCompanion(
      saleId: Value(saleId),
      position: Value(position),
      kind: Value(kind),
      appliedMinor: Value(appliedMinor),
      receivedMinor: Value(receivedMinor),
      changeMinor: Value(changeMinor),
      reference: reference == null && nullToAbsent
          ? const Value.absent()
          : Value(reference),
    );
  }

  factory SalePaymentRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SalePaymentRecord(
      saleId: serializer.fromJson<String>(json['saleId']),
      position: serializer.fromJson<int>(json['position']),
      kind: serializer.fromJson<String>(json['kind']),
      appliedMinor: serializer.fromJson<int>(json['appliedMinor']),
      receivedMinor: serializer.fromJson<int>(json['receivedMinor']),
      changeMinor: serializer.fromJson<int>(json['changeMinor']),
      reference: serializer.fromJson<String?>(json['reference']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'saleId': serializer.toJson<String>(saleId),
      'position': serializer.toJson<int>(position),
      'kind': serializer.toJson<String>(kind),
      'appliedMinor': serializer.toJson<int>(appliedMinor),
      'receivedMinor': serializer.toJson<int>(receivedMinor),
      'changeMinor': serializer.toJson<int>(changeMinor),
      'reference': serializer.toJson<String?>(reference),
    };
  }

  SalePaymentRecord copyWith({
    String? saleId,
    int? position,
    String? kind,
    int? appliedMinor,
    int? receivedMinor,
    int? changeMinor,
    Value<String?> reference = const Value.absent(),
  }) => SalePaymentRecord(
    saleId: saleId ?? this.saleId,
    position: position ?? this.position,
    kind: kind ?? this.kind,
    appliedMinor: appliedMinor ?? this.appliedMinor,
    receivedMinor: receivedMinor ?? this.receivedMinor,
    changeMinor: changeMinor ?? this.changeMinor,
    reference: reference.present ? reference.value : this.reference,
  );
  SalePaymentRecord copyWithCompanion(SalePaymentRecordsCompanion data) {
    return SalePaymentRecord(
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      position: data.position.present ? data.position.value : this.position,
      kind: data.kind.present ? data.kind.value : this.kind,
      appliedMinor: data.appliedMinor.present
          ? data.appliedMinor.value
          : this.appliedMinor,
      receivedMinor: data.receivedMinor.present
          ? data.receivedMinor.value
          : this.receivedMinor,
      changeMinor: data.changeMinor.present
          ? data.changeMinor.value
          : this.changeMinor,
      reference: data.reference.present ? data.reference.value : this.reference,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SalePaymentRecord(')
          ..write('saleId: $saleId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('appliedMinor: $appliedMinor, ')
          ..write('receivedMinor: $receivedMinor, ')
          ..write('changeMinor: $changeMinor, ')
          ..write('reference: $reference')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    saleId,
    position,
    kind,
    appliedMinor,
    receivedMinor,
    changeMinor,
    reference,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SalePaymentRecord &&
          other.saleId == this.saleId &&
          other.position == this.position &&
          other.kind == this.kind &&
          other.appliedMinor == this.appliedMinor &&
          other.receivedMinor == this.receivedMinor &&
          other.changeMinor == this.changeMinor &&
          other.reference == this.reference);
}

class SalePaymentRecordsCompanion extends UpdateCompanion<SalePaymentRecord> {
  final Value<String> saleId;
  final Value<int> position;
  final Value<String> kind;
  final Value<int> appliedMinor;
  final Value<int> receivedMinor;
  final Value<int> changeMinor;
  final Value<String?> reference;
  final Value<int> rowid;
  const SalePaymentRecordsCompanion({
    this.saleId = const Value.absent(),
    this.position = const Value.absent(),
    this.kind = const Value.absent(),
    this.appliedMinor = const Value.absent(),
    this.receivedMinor = const Value.absent(),
    this.changeMinor = const Value.absent(),
    this.reference = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SalePaymentRecordsCompanion.insert({
    required String saleId,
    required int position,
    required String kind,
    required int appliedMinor,
    required int receivedMinor,
    required int changeMinor,
    this.reference = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : saleId = Value(saleId),
       position = Value(position),
       kind = Value(kind),
       appliedMinor = Value(appliedMinor),
       receivedMinor = Value(receivedMinor),
       changeMinor = Value(changeMinor);
  static Insertable<SalePaymentRecord> custom({
    Expression<String>? saleId,
    Expression<int>? position,
    Expression<String>? kind,
    Expression<int>? appliedMinor,
    Expression<int>? receivedMinor,
    Expression<int>? changeMinor,
    Expression<String>? reference,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (saleId != null) 'sale_id': saleId,
      if (position != null) 'position': position,
      if (kind != null) 'kind': kind,
      if (appliedMinor != null) 'applied_minor': appliedMinor,
      if (receivedMinor != null) 'received_minor': receivedMinor,
      if (changeMinor != null) 'change_minor': changeMinor,
      if (reference != null) 'reference': reference,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SalePaymentRecordsCompanion copyWith({
    Value<String>? saleId,
    Value<int>? position,
    Value<String>? kind,
    Value<int>? appliedMinor,
    Value<int>? receivedMinor,
    Value<int>? changeMinor,
    Value<String?>? reference,
    Value<int>? rowid,
  }) {
    return SalePaymentRecordsCompanion(
      saleId: saleId ?? this.saleId,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      appliedMinor: appliedMinor ?? this.appliedMinor,
      receivedMinor: receivedMinor ?? this.receivedMinor,
      changeMinor: changeMinor ?? this.changeMinor,
      reference: reference ?? this.reference,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (appliedMinor.present) {
      map['applied_minor'] = Variable<int>(appliedMinor.value);
    }
    if (receivedMinor.present) {
      map['received_minor'] = Variable<int>(receivedMinor.value);
    }
    if (changeMinor.present) {
      map['change_minor'] = Variable<int>(changeMinor.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SalePaymentRecordsCompanion(')
          ..write('saleId: $saleId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('appliedMinor: $appliedMinor, ')
          ..write('receivedMinor: $receivedMinor, ')
          ..write('changeMinor: $changeMinor, ')
          ..write('reference: $reference, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckoutAttemptRecordsTable extends CheckoutAttemptRecords
    with TableInfo<$CheckoutAttemptRecordsTable, CheckoutAttemptRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckoutAttemptRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES store_profiles (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (state IN (\'open\', \'completed\', \'abandoned\', \'superseded\'))',
  );
  static const VerificationMeta _replacesIdMeta = const VerificationMeta(
    'replacesId',
  );
  @override
  late final GeneratedColumn<String> replacesId = GeneratedColumn<String>(
    'replaces_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES customer_records (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creditMinorMeta = const VerificationMeta(
    'creditMinor',
  );
  @override
  late final GeneratedColumn<int> creditMinor = GeneratedColumn<int>(
    'credit_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confirmedCountMeta = const VerificationMeta(
    'confirmedCount',
  );
  @override
  late final GeneratedColumn<int> confirmedCount = GeneratedColumn<int>(
    'confirmed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    storeId,
    draftId,
    state,
    replacesId,
    payload,
    customerId,
    customerName,
    creditMinor,
    confirmedCount,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkout_attempt_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckoutAttemptRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('replaces_id')) {
      context.handle(
        _replacesIdMeta,
        replacesId.isAcceptableOrUnknown(data['replaces_id']!, _replacesIdMeta),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('credit_minor')) {
      context.handle(
        _creditMinorMeta,
        creditMinor.isAcceptableOrUnknown(
          data['credit_minor']!,
          _creditMinorMeta,
        ),
      );
    }
    if (data.containsKey('confirmed_count')) {
      context.handle(
        _confirmedCountMeta,
        confirmedCount.isAcceptableOrUnknown(
          data['confirmed_count']!,
          _confirmedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_confirmedCountMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CheckoutAttemptRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckoutAttemptRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      replacesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}replaces_id'],
      ),
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      ),
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      creditMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_minor'],
      ),
      confirmedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmed_count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CheckoutAttemptRecordsTable createAlias(String alias) {
    return $CheckoutAttemptRecordsTable(attachedDatabase, alias);
  }
}

class CheckoutAttemptRecord extends DataClass
    implements Insertable<CheckoutAttemptRecord> {
  final String id;
  final String storeId;
  final String draftId;
  final String state;
  final String? replacesId;
  final String payload;
  final String? customerId;
  final String? customerName;
  final int? creditMinor;
  final int confirmedCount;
  final int createdAt;
  final int updatedAt;
  const CheckoutAttemptRecord({
    required this.id,
    required this.storeId,
    required this.draftId,
    required this.state,
    this.replacesId,
    required this.payload,
    this.customerId,
    this.customerName,
    this.creditMinor,
    required this.confirmedCount,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['store_id'] = Variable<String>(storeId);
    map['draft_id'] = Variable<String>(draftId);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || replacesId != null) {
      map['replaces_id'] = Variable<String>(replacesId);
    }
    map['payload'] = Variable<String>(payload);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<String>(customerId);
    }
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || creditMinor != null) {
      map['credit_minor'] = Variable<int>(creditMinor);
    }
    map['confirmed_count'] = Variable<int>(confirmedCount);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CheckoutAttemptRecordsCompanion toCompanion(bool nullToAbsent) {
    return CheckoutAttemptRecordsCompanion(
      id: Value(id),
      storeId: Value(storeId),
      draftId: Value(draftId),
      state: Value(state),
      replacesId: replacesId == null && nullToAbsent
          ? const Value.absent()
          : Value(replacesId),
      payload: Value(payload),
      customerId: customerId == null && nullToAbsent
          ? const Value.absent()
          : Value(customerId),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      creditMinor: creditMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(creditMinor),
      confirmedCount: Value(confirmedCount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CheckoutAttemptRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckoutAttemptRecord(
      id: serializer.fromJson<String>(json['id']),
      storeId: serializer.fromJson<String>(json['storeId']),
      draftId: serializer.fromJson<String>(json['draftId']),
      state: serializer.fromJson<String>(json['state']),
      replacesId: serializer.fromJson<String?>(json['replacesId']),
      payload: serializer.fromJson<String>(json['payload']),
      customerId: serializer.fromJson<String?>(json['customerId']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      creditMinor: serializer.fromJson<int?>(json['creditMinor']),
      confirmedCount: serializer.fromJson<int>(json['confirmedCount']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'storeId': serializer.toJson<String>(storeId),
      'draftId': serializer.toJson<String>(draftId),
      'state': serializer.toJson<String>(state),
      'replacesId': serializer.toJson<String?>(replacesId),
      'payload': serializer.toJson<String>(payload),
      'customerId': serializer.toJson<String?>(customerId),
      'customerName': serializer.toJson<String?>(customerName),
      'creditMinor': serializer.toJson<int?>(creditMinor),
      'confirmedCount': serializer.toJson<int>(confirmedCount),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  CheckoutAttemptRecord copyWith({
    String? id,
    String? storeId,
    String? draftId,
    String? state,
    Value<String?> replacesId = const Value.absent(),
    String? payload,
    Value<String?> customerId = const Value.absent(),
    Value<String?> customerName = const Value.absent(),
    Value<int?> creditMinor = const Value.absent(),
    int? confirmedCount,
    int? createdAt,
    int? updatedAt,
  }) => CheckoutAttemptRecord(
    id: id ?? this.id,
    storeId: storeId ?? this.storeId,
    draftId: draftId ?? this.draftId,
    state: state ?? this.state,
    replacesId: replacesId.present ? replacesId.value : this.replacesId,
    payload: payload ?? this.payload,
    customerId: customerId.present ? customerId.value : this.customerId,
    customerName: customerName.present ? customerName.value : this.customerName,
    creditMinor: creditMinor.present ? creditMinor.value : this.creditMinor,
    confirmedCount: confirmedCount ?? this.confirmedCount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CheckoutAttemptRecord copyWithCompanion(
    CheckoutAttemptRecordsCompanion data,
  ) {
    return CheckoutAttemptRecord(
      id: data.id.present ? data.id.value : this.id,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      state: data.state.present ? data.state.value : this.state,
      replacesId: data.replacesId.present
          ? data.replacesId.value
          : this.replacesId,
      payload: data.payload.present ? data.payload.value : this.payload,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      creditMinor: data.creditMinor.present
          ? data.creditMinor.value
          : this.creditMinor,
      confirmedCount: data.confirmedCount.present
          ? data.confirmedCount.value
          : this.confirmedCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckoutAttemptRecord(')
          ..write('id: $id, ')
          ..write('storeId: $storeId, ')
          ..write('draftId: $draftId, ')
          ..write('state: $state, ')
          ..write('replacesId: $replacesId, ')
          ..write('payload: $payload, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('creditMinor: $creditMinor, ')
          ..write('confirmedCount: $confirmedCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    storeId,
    draftId,
    state,
    replacesId,
    payload,
    customerId,
    customerName,
    creditMinor,
    confirmedCount,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckoutAttemptRecord &&
          other.id == this.id &&
          other.storeId == this.storeId &&
          other.draftId == this.draftId &&
          other.state == this.state &&
          other.replacesId == this.replacesId &&
          other.payload == this.payload &&
          other.customerId == this.customerId &&
          other.customerName == this.customerName &&
          other.creditMinor == this.creditMinor &&
          other.confirmedCount == this.confirmedCount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CheckoutAttemptRecordsCompanion
    extends UpdateCompanion<CheckoutAttemptRecord> {
  final Value<String> id;
  final Value<String> storeId;
  final Value<String> draftId;
  final Value<String> state;
  final Value<String?> replacesId;
  final Value<String> payload;
  final Value<String?> customerId;
  final Value<String?> customerName;
  final Value<int?> creditMinor;
  final Value<int> confirmedCount;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CheckoutAttemptRecordsCompanion({
    this.id = const Value.absent(),
    this.storeId = const Value.absent(),
    this.draftId = const Value.absent(),
    this.state = const Value.absent(),
    this.replacesId = const Value.absent(),
    this.payload = const Value.absent(),
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.creditMinor = const Value.absent(),
    this.confirmedCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckoutAttemptRecordsCompanion.insert({
    required String id,
    required String storeId,
    required String draftId,
    required String state,
    this.replacesId = const Value.absent(),
    required String payload,
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.creditMinor = const Value.absent(),
    required int confirmedCount,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       storeId = Value(storeId),
       draftId = Value(draftId),
       state = Value(state),
       payload = Value(payload),
       confirmedCount = Value(confirmedCount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CheckoutAttemptRecord> custom({
    Expression<String>? id,
    Expression<String>? storeId,
    Expression<String>? draftId,
    Expression<String>? state,
    Expression<String>? replacesId,
    Expression<String>? payload,
    Expression<String>? customerId,
    Expression<String>? customerName,
    Expression<int>? creditMinor,
    Expression<int>? confirmedCount,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (storeId != null) 'store_id': storeId,
      if (draftId != null) 'draft_id': draftId,
      if (state != null) 'state': state,
      if (replacesId != null) 'replaces_id': replacesId,
      if (payload != null) 'payload': payload,
      if (customerId != null) 'customer_id': customerId,
      if (customerName != null) 'customer_name': customerName,
      if (creditMinor != null) 'credit_minor': creditMinor,
      if (confirmedCount != null) 'confirmed_count': confirmedCount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckoutAttemptRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? storeId,
    Value<String>? draftId,
    Value<String>? state,
    Value<String?>? replacesId,
    Value<String>? payload,
    Value<String?>? customerId,
    Value<String?>? customerName,
    Value<int?>? creditMinor,
    Value<int>? confirmedCount,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return CheckoutAttemptRecordsCompanion(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      draftId: draftId ?? this.draftId,
      state: state ?? this.state,
      replacesId: replacesId ?? this.replacesId,
      payload: payload ?? this.payload,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      creditMinor: creditMinor ?? this.creditMinor,
      confirmedCount: confirmedCount ?? this.confirmedCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (replacesId.present) {
      map['replaces_id'] = Variable<String>(replacesId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (creditMinor.present) {
      map['credit_minor'] = Variable<int>(creditMinor.value);
    }
    if (confirmedCount.present) {
      map['confirmed_count'] = Variable<int>(confirmedCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckoutAttemptRecordsCompanion(')
          ..write('id: $id, ')
          ..write('storeId: $storeId, ')
          ..write('draftId: $draftId, ')
          ..write('state: $state, ')
          ..write('replacesId: $replacesId, ')
          ..write('payload: $payload, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('creditMinor: $creditMinor, ')
          ..write('confirmedCount: $confirmedCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomerAccountEntriesTable extends CustomerAccountEntries
    with TableInfo<$CustomerAccountEntriesTable, CustomerAccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomerAccountEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 36,
      maxTextLength: 36,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES customer_records (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
    'sale_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sale_records (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kind IN (\'debt\', \'repayment\'))',
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balanceAfterMinorMeta = const VerificationMeta(
    'balanceAfterMinor',
  );
  @override
  late final GeneratedColumn<int> balanceAfterMinor = GeneratedColumn<int>(
    'balance_after_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    customerId,
    saleId,
    kind,
    amountMinor,
    balanceAfterMinor,
    sequence,
    note,
    deviceId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customer_account_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomerAccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('sale_id')) {
      context.handle(
        _saleIdMeta,
        saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('balance_after_minor')) {
      context.handle(
        _balanceAfterMinorMeta,
        balanceAfterMinor.isAcceptableOrUnknown(
          data['balance_after_minor']!,
          _balanceAfterMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_balanceAfterMinorMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomerAccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomerAccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      saleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      balanceAfterMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_after_minor'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CustomerAccountEntriesTable createAlias(String alias) {
    return $CustomerAccountEntriesTable(attachedDatabase, alias);
  }
}

class CustomerAccountRow extends DataClass
    implements Insertable<CustomerAccountRow> {
  final String id;
  final String customerId;
  final String? saleId;
  final String kind;
  final int amountMinor;
  final int balanceAfterMinor;
  final int sequence;
  final String? note;
  final String deviceId;
  final int createdAt;
  const CustomerAccountRow({
    required this.id,
    required this.customerId,
    this.saleId,
    required this.kind,
    required this.amountMinor,
    required this.balanceAfterMinor,
    required this.sequence,
    this.note,
    required this.deviceId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['customer_id'] = Variable<String>(customerId);
    if (!nullToAbsent || saleId != null) {
      map['sale_id'] = Variable<String>(saleId);
    }
    map['kind'] = Variable<String>(kind);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['balance_after_minor'] = Variable<int>(balanceAfterMinor);
    map['sequence'] = Variable<int>(sequence);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['device_id'] = Variable<String>(deviceId);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  CustomerAccountEntriesCompanion toCompanion(bool nullToAbsent) {
    return CustomerAccountEntriesCompanion(
      id: Value(id),
      customerId: Value(customerId),
      saleId: saleId == null && nullToAbsent
          ? const Value.absent()
          : Value(saleId),
      kind: Value(kind),
      amountMinor: Value(amountMinor),
      balanceAfterMinor: Value(balanceAfterMinor),
      sequence: Value(sequence),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      deviceId: Value(deviceId),
      createdAt: Value(createdAt),
    );
  }

  factory CustomerAccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomerAccountRow(
      id: serializer.fromJson<String>(json['id']),
      customerId: serializer.fromJson<String>(json['customerId']),
      saleId: serializer.fromJson<String?>(json['saleId']),
      kind: serializer.fromJson<String>(json['kind']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      balanceAfterMinor: serializer.fromJson<int>(json['balanceAfterMinor']),
      sequence: serializer.fromJson<int>(json['sequence']),
      note: serializer.fromJson<String?>(json['note']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'customerId': serializer.toJson<String>(customerId),
      'saleId': serializer.toJson<String?>(saleId),
      'kind': serializer.toJson<String>(kind),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'balanceAfterMinor': serializer.toJson<int>(balanceAfterMinor),
      'sequence': serializer.toJson<int>(sequence),
      'note': serializer.toJson<String?>(note),
      'deviceId': serializer.toJson<String>(deviceId),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  CustomerAccountRow copyWith({
    String? id,
    String? customerId,
    Value<String?> saleId = const Value.absent(),
    String? kind,
    int? amountMinor,
    int? balanceAfterMinor,
    int? sequence,
    Value<String?> note = const Value.absent(),
    String? deviceId,
    int? createdAt,
  }) => CustomerAccountRow(
    id: id ?? this.id,
    customerId: customerId ?? this.customerId,
    saleId: saleId.present ? saleId.value : this.saleId,
    kind: kind ?? this.kind,
    amountMinor: amountMinor ?? this.amountMinor,
    balanceAfterMinor: balanceAfterMinor ?? this.balanceAfterMinor,
    sequence: sequence ?? this.sequence,
    note: note.present ? note.value : this.note,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
  );
  CustomerAccountRow copyWithCompanion(CustomerAccountEntriesCompanion data) {
    return CustomerAccountRow(
      id: data.id.present ? data.id.value : this.id,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      kind: data.kind.present ? data.kind.value : this.kind,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      balanceAfterMinor: data.balanceAfterMinor.present
          ? data.balanceAfterMinor.value
          : this.balanceAfterMinor,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      note: data.note.present ? data.note.value : this.note,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomerAccountRow(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('saleId: $saleId, ')
          ..write('kind: $kind, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('balanceAfterMinor: $balanceAfterMinor, ')
          ..write('sequence: $sequence, ')
          ..write('note: $note, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    customerId,
    saleId,
    kind,
    amountMinor,
    balanceAfterMinor,
    sequence,
    note,
    deviceId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomerAccountRow &&
          other.id == this.id &&
          other.customerId == this.customerId &&
          other.saleId == this.saleId &&
          other.kind == this.kind &&
          other.amountMinor == this.amountMinor &&
          other.balanceAfterMinor == this.balanceAfterMinor &&
          other.sequence == this.sequence &&
          other.note == this.note &&
          other.deviceId == this.deviceId &&
          other.createdAt == this.createdAt);
}

class CustomerAccountEntriesCompanion
    extends UpdateCompanion<CustomerAccountRow> {
  final Value<String> id;
  final Value<String> customerId;
  final Value<String?> saleId;
  final Value<String> kind;
  final Value<int> amountMinor;
  final Value<int> balanceAfterMinor;
  final Value<int> sequence;
  final Value<String?> note;
  final Value<String> deviceId;
  final Value<int> createdAt;
  final Value<int> rowid;
  const CustomerAccountEntriesCompanion({
    this.id = const Value.absent(),
    this.customerId = const Value.absent(),
    this.saleId = const Value.absent(),
    this.kind = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.balanceAfterMinor = const Value.absent(),
    this.sequence = const Value.absent(),
    this.note = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomerAccountEntriesCompanion.insert({
    required String id,
    required String customerId,
    this.saleId = const Value.absent(),
    required String kind,
    required int amountMinor,
    required int balanceAfterMinor,
    required int sequence,
    this.note = const Value.absent(),
    required String deviceId,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       customerId = Value(customerId),
       kind = Value(kind),
       amountMinor = Value(amountMinor),
       balanceAfterMinor = Value(balanceAfterMinor),
       sequence = Value(sequence),
       deviceId = Value(deviceId),
       createdAt = Value(createdAt);
  static Insertable<CustomerAccountRow> custom({
    Expression<String>? id,
    Expression<String>? customerId,
    Expression<String>? saleId,
    Expression<String>? kind,
    Expression<int>? amountMinor,
    Expression<int>? balanceAfterMinor,
    Expression<int>? sequence,
    Expression<String>? note,
    Expression<String>? deviceId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (customerId != null) 'customer_id': customerId,
      if (saleId != null) 'sale_id': saleId,
      if (kind != null) 'kind': kind,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (balanceAfterMinor != null) 'balance_after_minor': balanceAfterMinor,
      if (sequence != null) 'sequence': sequence,
      if (note != null) 'note': note,
      if (deviceId != null) 'device_id': deviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomerAccountEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? customerId,
    Value<String?>? saleId,
    Value<String>? kind,
    Value<int>? amountMinor,
    Value<int>? balanceAfterMinor,
    Value<int>? sequence,
    Value<String?>? note,
    Value<String>? deviceId,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return CustomerAccountEntriesCompanion(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      saleId: saleId ?? this.saleId,
      kind: kind ?? this.kind,
      amountMinor: amountMinor ?? this.amountMinor,
      balanceAfterMinor: balanceAfterMinor ?? this.balanceAfterMinor,
      sequence: sequence ?? this.sequence,
      note: note ?? this.note,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (balanceAfterMinor.present) {
      map['balance_after_minor'] = Variable<int>(balanceAfterMinor.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomerAccountEntriesCompanion(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('saleId: $saleId, ')
          ..write('kind: $kind, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('balanceAfterMinor: $balanceAfterMinor, ')
          ..write('sequence: $sequence, ')
          ..write('note: $note, ')
          ..write('deviceId: $deviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $StoreProfilesTable storeProfiles = $StoreProfilesTable(this);
  late final $CatalogCategoriesTable catalogCategories =
      $CatalogCategoriesTable(this);
  late final $CatalogProductsTable catalogProducts = $CatalogProductsTable(
    this,
  );
  late final $ProductCostRecordsTable productCostRecords =
      $ProductCostRecordsTable(this);
  late final $ProductPriceRecordsTable productPriceRecords =
      $ProductPriceRecordsTable(this);
  late final $CatalogBarcodesTable catalogBarcodes = $CatalogBarcodesTable(
    this,
  );
  late final $DiscountRulesTable discountRules = $DiscountRulesTable(this);
  late final $TaxRuleRecordsTable taxRuleRecords = $TaxRuleRecordsTable(this);
  late final $SavedDraftRecordsTable savedDraftRecords =
      $SavedDraftRecordsTable(this);
  late final $CustomerRecordsTable customerRecords = $CustomerRecordsTable(
    this,
  );
  late final $SaleRecordsTable saleRecords = $SaleRecordsTable(this);
  late final $SaleLineRecordsTable saleLineRecords = $SaleLineRecordsTable(
    this,
  );
  late final $SalePaymentRecordsTable salePaymentRecords =
      $SalePaymentRecordsTable(this);
  late final $CheckoutAttemptRecordsTable checkoutAttemptRecords =
      $CheckoutAttemptRecordsTable(this);
  late final $CustomerAccountEntriesTable customerAccountEntries =
      $CustomerAccountEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    storeProfiles,
    catalogCategories,
    catalogProducts,
    productCostRecords,
    productPriceRecords,
    catalogBarcodes,
    discountRules,
    taxRuleRecords,
    savedDraftRecords,
    customerRecords,
    saleRecords,
    saleLineRecords,
    salePaymentRecords,
    checkoutAttemptRecords,
    customerAccountEntries,
  ];
}

typedef $$StoreProfilesTableCreateCompanionBuilder =
    StoreProfilesCompanion Function({
      required String id,
      required String slot,
      required String businessName,
      required String countryPackId,
      required int countryPackVersion,
      required String currencyCode,
      required String locale,
      required String deviceId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$StoreProfilesTableUpdateCompanionBuilder =
    StoreProfilesCompanion Function({
      Value<String> id,
      Value<String> slot,
      Value<String> businessName,
      Value<String> countryPackId,
      Value<int> countryPackVersion,
      Value<String> currencyCode,
      Value<String> locale,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

final class $$StoreProfilesTableReferences
    extends BaseReferences<_$AppDatabase, $StoreProfilesTable, StoreProfile> {
  $$StoreProfilesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SavedDraftRecordsTable, List<SavedDraftRecord>>
  _savedDraftRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.savedDraftRecords,
        aliasName: 'store_profiles__id__saved_draft_records__store_id',
      );

  $$SavedDraftRecordsTableProcessedTableManager get savedDraftRecordsRefs {
    final manager = $$SavedDraftRecordsTableTableManager(
      $_db,
      $_db.savedDraftRecords,
    ).filter((f) => f.storeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _savedDraftRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CustomerRecordsTable, List<CustomerRecord>>
  _customerRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.customerRecords,
    aliasName: 'store_profiles__id__customer_records__store_id',
  );

  $$CustomerRecordsTableProcessedTableManager get customerRecordsRefs {
    final manager = $$CustomerRecordsTableTableManager(
      $_db,
      $_db.customerRecords,
    ).filter((f) => f.storeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _customerRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SaleRecordsTable, List<SaleRecord>>
  _saleRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.saleRecords,
    aliasName: 'store_profiles__id__sale_records__store_id',
  );

  $$SaleRecordsTableProcessedTableManager get saleRecordsRefs {
    final manager = $$SaleRecordsTableTableManager(
      $_db,
      $_db.saleRecords,
    ).filter((f) => f.storeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_saleRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $CheckoutAttemptRecordsTable,
    List<CheckoutAttemptRecord>
  >
  _checkoutAttemptRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.checkoutAttemptRecords,
        aliasName: 'store_profiles__id__checkout_attempt_records__store_id',
      );

  $$CheckoutAttemptRecordsTableProcessedTableManager
  get checkoutAttemptRecordsRefs {
    final manager = $$CheckoutAttemptRecordsTableTableManager(
      $_db,
      $_db.checkoutAttemptRecords,
    ).filter((f) => f.storeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _checkoutAttemptRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StoreProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $StoreProfilesTable> {
  $$StoreProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryPackId => $composableBuilder(
    column: $table.countryPackId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get countryPackVersion => $composableBuilder(
    column: $table.countryPackVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> savedDraftRecordsRefs(
    Expression<bool> Function($$SavedDraftRecordsTableFilterComposer f) f,
  ) {
    final $$SavedDraftRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedDraftRecords,
      getReferencedColumn: (t) => t.storeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedDraftRecordsTableFilterComposer(
            $db: $db,
            $table: $db.savedDraftRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> customerRecordsRefs(
    Expression<bool> Function($$CustomerRecordsTableFilterComposer f) f,
  ) {
    final $$CustomerRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.storeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableFilterComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> saleRecordsRefs(
    Expression<bool> Function($$SaleRecordsTableFilterComposer f) f,
  ) {
    final $$SaleRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.storeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableFilterComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> checkoutAttemptRecordsRefs(
    Expression<bool> Function($$CheckoutAttemptRecordsTableFilterComposer f) f,
  ) {
    final $$CheckoutAttemptRecordsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.checkoutAttemptRecords,
          getReferencedColumn: (t) => t.storeId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CheckoutAttemptRecordsTableFilterComposer(
                $db: $db,
                $table: $db.checkoutAttemptRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$StoreProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $StoreProfilesTable> {
  $$StoreProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryPackId => $composableBuilder(
    column: $table.countryPackId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get countryPackVersion => $composableBuilder(
    column: $table.countryPackVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoreProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoreProfilesTable> {
  $$StoreProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get slot =>
      $composableBuilder(column: $table.slot, builder: (column) => column);

  GeneratedColumn<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get countryPackId => $composableBuilder(
    column: $table.countryPackId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get countryPackVersion => $composableBuilder(
    column: $table.countryPackVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );

  Expression<T> savedDraftRecordsRefs<T extends Object>(
    Expression<T> Function($$SavedDraftRecordsTableAnnotationComposer a) f,
  ) {
    final $$SavedDraftRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.savedDraftRecords,
          getReferencedColumn: (t) => t.storeId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SavedDraftRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.savedDraftRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> customerRecordsRefs<T extends Object>(
    Expression<T> Function($$CustomerRecordsTableAnnotationComposer a) f,
  ) {
    final $$CustomerRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.storeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> saleRecordsRefs<T extends Object>(
    Expression<T> Function($$SaleRecordsTableAnnotationComposer a) f,
  ) {
    final $$SaleRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.storeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> checkoutAttemptRecordsRefs<T extends Object>(
    Expression<T> Function($$CheckoutAttemptRecordsTableAnnotationComposer a) f,
  ) {
    final $$CheckoutAttemptRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.checkoutAttemptRecords,
          getReferencedColumn: (t) => t.storeId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CheckoutAttemptRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.checkoutAttemptRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$StoreProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoreProfilesTable,
          StoreProfile,
          $$StoreProfilesTableFilterComposer,
          $$StoreProfilesTableOrderingComposer,
          $$StoreProfilesTableAnnotationComposer,
          $$StoreProfilesTableCreateCompanionBuilder,
          $$StoreProfilesTableUpdateCompanionBuilder,
          (StoreProfile, $$StoreProfilesTableReferences),
          StoreProfile,
          PrefetchHooks Function({
            bool savedDraftRecordsRefs,
            bool customerRecordsRefs,
            bool saleRecordsRefs,
            bool checkoutAttemptRecordsRefs,
          })
        > {
  $$StoreProfilesTableTableManager(_$AppDatabase db, $StoreProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoreProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoreProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoreProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> slot = const Value.absent(),
                Value<String> businessName = const Value.absent(),
                Value<String> countryPackId = const Value.absent(),
                Value<int> countryPackVersion = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StoreProfilesCompanion(
                id: id,
                slot: slot,
                businessName: businessName,
                countryPackId: countryPackId,
                countryPackVersion: countryPackVersion,
                currencyCode: currencyCode,
                locale: locale,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String slot,
                required String businessName,
                required String countryPackId,
                required int countryPackVersion,
                required String currencyCode,
                required String locale,
                required String deviceId,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => StoreProfilesCompanion.insert(
                id: id,
                slot: slot,
                businessName: businessName,
                countryPackId: countryPackId,
                countryPackVersion: countryPackVersion,
                currencyCode: currencyCode,
                locale: locale,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StoreProfilesTable, StoreProfile>(table),
                  $$StoreProfilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                savedDraftRecordsRefs = false,
                customerRecordsRefs = false,
                saleRecordsRefs = false,
                checkoutAttemptRecordsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (savedDraftRecordsRefs) db.savedDraftRecords,
                    if (customerRecordsRefs) db.customerRecords,
                    if (saleRecordsRefs) db.saleRecords,
                    if (checkoutAttemptRecordsRefs) db.checkoutAttemptRecords,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (savedDraftRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          StoreProfile,
                          $StoreProfilesTable,
                          SavedDraftRecord,
                          $SavedDraftRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StoreProfilesTableReferences
                              ._savedDraftRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StoreProfilesTableReferences(
                                db,
                                table,
                                p0,
                              ).savedDraftRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'store_id',
                          typedResults: items,
                        ),
                      if (customerRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          StoreProfile,
                          $StoreProfilesTable,
                          CustomerRecord,
                          $CustomerRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StoreProfilesTableReferences
                              ._customerRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StoreProfilesTableReferences(
                                db,
                                table,
                                p0,
                              ).customerRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'store_id',
                          typedResults: items,
                        ),
                      if (saleRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          StoreProfile,
                          $StoreProfilesTable,
                          SaleRecord,
                          $SaleRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StoreProfilesTableReferences
                              ._saleRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StoreProfilesTableReferences(
                                db,
                                table,
                                p0,
                              ).saleRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'store_id',
                          typedResults: items,
                        ),
                      if (checkoutAttemptRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          StoreProfile,
                          $StoreProfilesTable,
                          CheckoutAttemptRecord,
                          $CheckoutAttemptRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StoreProfilesTableReferences
                              ._checkoutAttemptRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StoreProfilesTableReferences(
                                db,
                                table,
                                p0,
                              ).checkoutAttemptRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'store_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$StoreProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoreProfilesTable,
      StoreProfile,
      $$StoreProfilesTableFilterComposer,
      $$StoreProfilesTableOrderingComposer,
      $$StoreProfilesTableAnnotationComposer,
      $$StoreProfilesTableCreateCompanionBuilder,
      $$StoreProfilesTableUpdateCompanionBuilder,
      (StoreProfile, $$StoreProfilesTableReferences),
      StoreProfile,
      PrefetchHooks Function({
        bool savedDraftRecordsRefs,
        bool customerRecordsRefs,
        bool saleRecordsRefs,
        bool checkoutAttemptRecordsRefs,
      })
    >;
typedef $$CatalogCategoriesTableCreateCompanionBuilder =
    CatalogCategoriesCompanion Function({
      required String id,
      required String name,
      required String deviceId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$CatalogCategoriesTableUpdateCompanionBuilder =
    CatalogCategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

final class $$CatalogCategoriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CatalogCategoriesTable,
          CatalogCategory
        > {
  $$CatalogCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$CatalogProductsTable, List<CatalogProduct>>
  _catalogProductsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.catalogProducts,
    aliasName: 'catalog_categories__id__catalog_products__category_id',
  );

  $$CatalogProductsTableProcessedTableManager get catalogProductsRefs {
    final manager = $$CatalogProductsTableTableManager(
      $_db,
      $_db.catalogProducts,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _catalogProductsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CatalogCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CatalogCategoriesTable> {
  $$CatalogCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> catalogProductsRefs(
    Expression<bool> Function($$CatalogProductsTableFilterComposer f) f,
  ) {
    final $$CatalogProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableFilterComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CatalogCategoriesTable> {
  $$CatalogCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CatalogCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatalogCategoriesTable> {
  $$CatalogCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );

  Expression<T> catalogProductsRefs<T extends Object>(
    Expression<T> Function($$CatalogProductsTableAnnotationComposer a) f,
  ) {
    final $$CatalogProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogCategoriesTable,
          CatalogCategory,
          $$CatalogCategoriesTableFilterComposer,
          $$CatalogCategoriesTableOrderingComposer,
          $$CatalogCategoriesTableAnnotationComposer,
          $$CatalogCategoriesTableCreateCompanionBuilder,
          $$CatalogCategoriesTableUpdateCompanionBuilder,
          (CatalogCategory, $$CatalogCategoriesTableReferences),
          CatalogCategory,
          PrefetchHooks Function({bool catalogProductsRefs})
        > {
  $$CatalogCategoriesTableTableManager(
    _$AppDatabase db,
    $CatalogCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogCategoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogCategoriesCompanion(
                id: id,
                name: name,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String deviceId,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => CatalogCategoriesCompanion.insert(
                id: id,
                name: name,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatalogCategoriesTable, CatalogCategory>(table),
                  $$CatalogCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({catalogProductsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (catalogProductsRefs) db.catalogProducts,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (catalogProductsRefs)
                    await $_getPrefetchedDataByColumns<
                      CatalogCategory,
                      $CatalogCategoriesTable,
                      CatalogProduct,
                      $CatalogProductsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CatalogCategoriesTableReferences
                          ._catalogProductsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CatalogCategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).catalogProductsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'category_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CatalogCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogCategoriesTable,
      CatalogCategory,
      $$CatalogCategoriesTableFilterComposer,
      $$CatalogCategoriesTableOrderingComposer,
      $$CatalogCategoriesTableAnnotationComposer,
      $$CatalogCategoriesTableCreateCompanionBuilder,
      $$CatalogCategoriesTableUpdateCompanionBuilder,
      (CatalogCategory, $$CatalogCategoriesTableReferences),
      CatalogCategory,
      PrefetchHooks Function({bool catalogProductsRefs})
    >;
typedef $$CatalogProductsTableCreateCompanionBuilder =
    CatalogProductsCompanion Function({
      required String id,
      required String name,
      Value<String?> categoryId,
      required int priceMinor,
      Value<int?> costMinor,
      Value<int> stockSteps,
      Value<int> reservedSteps,
      required String currencyCode,
      Value<String> unitCode,
      Value<String?> imagePath,
      required int currencyFractionDigits,
      Value<bool> isActive,
      required String deviceId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$CatalogProductsTableUpdateCompanionBuilder =
    CatalogProductsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> categoryId,
      Value<int> priceMinor,
      Value<int?> costMinor,
      Value<int> stockSteps,
      Value<int> reservedSteps,
      Value<String> currencyCode,
      Value<String> unitCode,
      Value<String?> imagePath,
      Value<int> currencyFractionDigits,
      Value<bool> isActive,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

final class $$CatalogProductsTableReferences
    extends
        BaseReferences<_$AppDatabase, $CatalogProductsTable, CatalogProduct> {
  $$CatalogProductsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatalogCategoriesTable _categoryIdTable(_$AppDatabase db) => db
      .catalogCategories
      .createAlias('catalog_products__category_id__catalog_categories__id');

  $$CatalogCategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$CatalogCategoriesTableTableManager(
      $_db,
      $_db.catalogCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ProductCostRecordsTable, List<ProductCostRecord>>
  _productCostRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productCostRecords,
        aliasName: 'catalog_products__id__product_cost_records__product_id',
      );

  $$ProductCostRecordsTableProcessedTableManager get productCostRecordsRefs {
    final manager = $$ProductCostRecordsTableTableManager(
      $_db,
      $_db.productCostRecords,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _productCostRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ProductPriceRecordsTable,
    List<ProductPriceRecord>
  >
  _productPriceRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productPriceRecords,
        aliasName: 'catalog_products__id__product_price_records__product_id',
      );

  $$ProductPriceRecordsTableProcessedTableManager get productPriceRecordsRefs {
    final manager = $$ProductPriceRecordsTableTableManager(
      $_db,
      $_db.productPriceRecords,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _productPriceRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CatalogBarcodesTable, List<CatalogBarcode>>
  _catalogBarcodesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.catalogBarcodes,
    aliasName: 'catalog_products__id__catalog_barcodes__product_id',
  );

  $$CatalogBarcodesTableProcessedTableManager get catalogBarcodesRefs {
    final manager = $$CatalogBarcodesTableTableManager(
      $_db,
      $_db.catalogBarcodes,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _catalogBarcodesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CatalogProductsTableFilterComposer
    extends Composer<_$AppDatabase, $CatalogProductsTable> {
  $$CatalogProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get costMinor => $composableBuilder(
    column: $table.costMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stockSteps => $composableBuilder(
    column: $table.stockSteps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reservedSteps => $composableBuilder(
    column: $table.reservedSteps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );

  $$CatalogCategoriesTableFilterComposer get categoryId {
    final $$CatalogCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.catalogCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.catalogCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> productCostRecordsRefs(
    Expression<bool> Function($$ProductCostRecordsTableFilterComposer f) f,
  ) {
    final $$ProductCostRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productCostRecords,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductCostRecordsTableFilterComposer(
            $db: $db,
            $table: $db.productCostRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productPriceRecordsRefs(
    Expression<bool> Function($$ProductPriceRecordsTableFilterComposer f) f,
  ) {
    final $$ProductPriceRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPriceRecords,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPriceRecordsTableFilterComposer(
            $db: $db,
            $table: $db.productPriceRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> catalogBarcodesRefs(
    Expression<bool> Function($$CatalogBarcodesTableFilterComposer f) f,
  ) {
    final $$CatalogBarcodesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogBarcodes,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogBarcodesTableFilterComposer(
            $db: $db,
            $table: $db.catalogBarcodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $CatalogProductsTable> {
  $$CatalogProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get costMinor => $composableBuilder(
    column: $table.costMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stockSteps => $composableBuilder(
    column: $table.stockSteps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reservedSteps => $composableBuilder(
    column: $table.reservedSteps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatalogCategoriesTableOrderingComposer get categoryId {
    final $$CatalogCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.catalogCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.catalogCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatalogProductsTable> {
  $$CatalogProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get costMinor =>
      $composableBuilder(column: $table.costMinor, builder: (column) => column);

  GeneratedColumn<int> get stockSteps => $composableBuilder(
    column: $table.stockSteps,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reservedSteps => $composableBuilder(
    column: $table.reservedSteps,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitCode =>
      $composableBuilder(column: $table.unitCode, builder: (column) => column);

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );

  $$CatalogCategoriesTableAnnotationComposer get categoryId {
    final $$CatalogCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.catalogCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CatalogCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.catalogCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  Expression<T> productCostRecordsRefs<T extends Object>(
    Expression<T> Function($$ProductCostRecordsTableAnnotationComposer a) f,
  ) {
    final $$ProductCostRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productCostRecords,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductCostRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.productCostRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> productPriceRecordsRefs<T extends Object>(
    Expression<T> Function($$ProductPriceRecordsTableAnnotationComposer a) f,
  ) {
    final $$ProductPriceRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productPriceRecords,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductPriceRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.productPriceRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> catalogBarcodesRefs<T extends Object>(
    Expression<T> Function($$CatalogBarcodesTableAnnotationComposer a) f,
  ) {
    final $$CatalogBarcodesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogBarcodes,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogBarcodesTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogBarcodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogProductsTable,
          CatalogProduct,
          $$CatalogProductsTableFilterComposer,
          $$CatalogProductsTableOrderingComposer,
          $$CatalogProductsTableAnnotationComposer,
          $$CatalogProductsTableCreateCompanionBuilder,
          $$CatalogProductsTableUpdateCompanionBuilder,
          (CatalogProduct, $$CatalogProductsTableReferences),
          CatalogProduct,
          PrefetchHooks Function({
            bool categoryId,
            bool productCostRecordsRefs,
            bool productPriceRecordsRefs,
            bool catalogBarcodesRefs,
          })
        > {
  $$CatalogProductsTableTableManager(
    _$AppDatabase db,
    $CatalogProductsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int> priceMinor = const Value.absent(),
                Value<int?> costMinor = const Value.absent(),
                Value<int> stockSteps = const Value.absent(),
                Value<int> reservedSteps = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> unitCode = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<int> currencyFractionDigits = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogProductsCompanion(
                id: id,
                name: name,
                categoryId: categoryId,
                priceMinor: priceMinor,
                costMinor: costMinor,
                stockSteps: stockSteps,
                reservedSteps: reservedSteps,
                currencyCode: currencyCode,
                unitCode: unitCode,
                imagePath: imagePath,
                currencyFractionDigits: currencyFractionDigits,
                isActive: isActive,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> categoryId = const Value.absent(),
                required int priceMinor,
                Value<int?> costMinor = const Value.absent(),
                Value<int> stockSteps = const Value.absent(),
                Value<int> reservedSteps = const Value.absent(),
                required String currencyCode,
                Value<String> unitCode = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                required int currencyFractionDigits,
                Value<bool> isActive = const Value.absent(),
                required String deviceId,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => CatalogProductsCompanion.insert(
                id: id,
                name: name,
                categoryId: categoryId,
                priceMinor: priceMinor,
                costMinor: costMinor,
                stockSteps: stockSteps,
                reservedSteps: reservedSteps,
                currencyCode: currencyCode,
                unitCode: unitCode,
                imagePath: imagePath,
                currencyFractionDigits: currencyFractionDigits,
                isActive: isActive,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatalogProductsTable, CatalogProduct>(table),
                  $$CatalogProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryId = false,
                productCostRecordsRefs = false,
                productPriceRecordsRefs = false,
                catalogBarcodesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productCostRecordsRefs) db.productCostRecords,
                    if (productPriceRecordsRefs) db.productPriceRecords,
                    if (catalogBarcodesRefs) db.catalogBarcodes,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categoryId,
                            referencedTable: $$CatalogProductsTableReferences
                                ._categoryIdTable(db),
                            referencedColumn: $$CatalogProductsTableReferences
                                ._categoryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productCostRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          CatalogProduct,
                          $CatalogProductsTable,
                          ProductCostRecord,
                          $ProductCostRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CatalogProductsTableReferences
                              ._productCostRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CatalogProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).productCostRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (productPriceRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          CatalogProduct,
                          $CatalogProductsTable,
                          ProductPriceRecord,
                          $ProductPriceRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CatalogProductsTableReferences
                              ._productPriceRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CatalogProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).productPriceRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (catalogBarcodesRefs)
                        await $_getPrefetchedDataByColumns<
                          CatalogProduct,
                          $CatalogProductsTable,
                          CatalogBarcode,
                          $CatalogBarcodesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CatalogProductsTableReferences
                              ._catalogBarcodesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CatalogProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).catalogBarcodesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CatalogProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogProductsTable,
      CatalogProduct,
      $$CatalogProductsTableFilterComposer,
      $$CatalogProductsTableOrderingComposer,
      $$CatalogProductsTableAnnotationComposer,
      $$CatalogProductsTableCreateCompanionBuilder,
      $$CatalogProductsTableUpdateCompanionBuilder,
      (CatalogProduct, $$CatalogProductsTableReferences),
      CatalogProduct,
      PrefetchHooks Function({
        bool categoryId,
        bool productCostRecordsRefs,
        bool productPriceRecordsRefs,
        bool catalogBarcodesRefs,
      })
    >;
typedef $$ProductCostRecordsTableCreateCompanionBuilder =
    ProductCostRecordsCompanion Function({
      Value<int> id,
      required String productId,
      Value<int?> costMinor,
      required String currencyCode,
      required int currencyFractionDigits,
      required String unitCode,
      required int recordedAt,
      required String deviceId,
    });
typedef $$ProductCostRecordsTableUpdateCompanionBuilder =
    ProductCostRecordsCompanion Function({
      Value<int> id,
      Value<String> productId,
      Value<int?> costMinor,
      Value<String> currencyCode,
      Value<int> currencyFractionDigits,
      Value<String> unitCode,
      Value<int> recordedAt,
      Value<String> deviceId,
    });

final class $$ProductCostRecordsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ProductCostRecordsTable,
          ProductCostRecord
        > {
  $$ProductCostRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatalogProductsTable _productIdTable(_$AppDatabase db) => db
      .catalogProducts
      .createAlias('product_cost_records__product_id__catalog_products__id');

  $$CatalogProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$CatalogProductsTableTableManager(
      $_db,
      $_db.catalogProducts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductCostRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductCostRecordsTable> {
  $$ProductCostRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get costMinor => $composableBuilder(
    column: $table.costMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  $$CatalogProductsTableFilterComposer get productId {
    final $$CatalogProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableFilterComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductCostRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductCostRecordsTable> {
  $$ProductCostRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get costMinor => $composableBuilder(
    column: $table.costMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatalogProductsTableOrderingComposer get productId {
    final $$CatalogProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableOrderingComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductCostRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductCostRecordsTable> {
  $$ProductCostRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get costMinor =>
      $composableBuilder(column: $table.costMinor, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitCode =>
      $composableBuilder(column: $table.unitCode, builder: (column) => column);

  GeneratedColumn<int> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  $$CatalogProductsTableAnnotationComposer get productId {
    final $$CatalogProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductCostRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductCostRecordsTable,
          ProductCostRecord,
          $$ProductCostRecordsTableFilterComposer,
          $$ProductCostRecordsTableOrderingComposer,
          $$ProductCostRecordsTableAnnotationComposer,
          $$ProductCostRecordsTableCreateCompanionBuilder,
          $$ProductCostRecordsTableUpdateCompanionBuilder,
          (ProductCostRecord, $$ProductCostRecordsTableReferences),
          ProductCostRecord,
          PrefetchHooks Function({bool productId})
        > {
  $$ProductCostRecordsTableTableManager(
    _$AppDatabase db,
    $ProductCostRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductCostRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductCostRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductCostRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int?> costMinor = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> currencyFractionDigits = const Value.absent(),
                Value<String> unitCode = const Value.absent(),
                Value<int> recordedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
              }) => ProductCostRecordsCompanion(
                id: id,
                productId: productId,
                costMinor: costMinor,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                unitCode: unitCode,
                recordedAt: recordedAt,
                deviceId: deviceId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String productId,
                Value<int?> costMinor = const Value.absent(),
                required String currencyCode,
                required int currencyFractionDigits,
                required String unitCode,
                required int recordedAt,
                required String deviceId,
              }) => ProductCostRecordsCompanion.insert(
                id: id,
                productId: productId,
                costMinor: costMinor,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                unitCode: unitCode,
                recordedAt: recordedAt,
                deviceId: deviceId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductCostRecordsTable, ProductCostRecord>(
                    table,
                  ),
                  $$ProductCostRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable: $$ProductCostRecordsTableReferences
                            ._productIdTable(db),
                        referencedColumn: $$ProductCostRecordsTableReferences
                            ._productIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ProductCostRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductCostRecordsTable,
      ProductCostRecord,
      $$ProductCostRecordsTableFilterComposer,
      $$ProductCostRecordsTableOrderingComposer,
      $$ProductCostRecordsTableAnnotationComposer,
      $$ProductCostRecordsTableCreateCompanionBuilder,
      $$ProductCostRecordsTableUpdateCompanionBuilder,
      (ProductCostRecord, $$ProductCostRecordsTableReferences),
      ProductCostRecord,
      PrefetchHooks Function({bool productId})
    >;
typedef $$ProductPriceRecordsTableCreateCompanionBuilder =
    ProductPriceRecordsCompanion Function({
      Value<int> id,
      required String productId,
      required int priceMinor,
      required String currencyCode,
      required int currencyFractionDigits,
      required String unitCode,
      required int recordedAt,
      required bool isBaseline,
      required String deviceId,
    });
typedef $$ProductPriceRecordsTableUpdateCompanionBuilder =
    ProductPriceRecordsCompanion Function({
      Value<int> id,
      Value<String> productId,
      Value<int> priceMinor,
      Value<String> currencyCode,
      Value<int> currencyFractionDigits,
      Value<String> unitCode,
      Value<int> recordedAt,
      Value<bool> isBaseline,
      Value<String> deviceId,
    });

final class $$ProductPriceRecordsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ProductPriceRecordsTable,
          ProductPriceRecord
        > {
  $$ProductPriceRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatalogProductsTable _productIdTable(_$AppDatabase db) => db
      .catalogProducts
      .createAlias('product_price_records__product_id__catalog_products__id');

  $$CatalogProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$CatalogProductsTableTableManager(
      $_db,
      $_db.catalogProducts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductPriceRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductPriceRecordsTable> {
  $$ProductPriceRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBaseline => $composableBuilder(
    column: $table.isBaseline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  $$CatalogProductsTableFilterComposer get productId {
    final $$CatalogProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableFilterComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPriceRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductPriceRecordsTable> {
  $$ProductPriceRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBaseline => $composableBuilder(
    column: $table.isBaseline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatalogProductsTableOrderingComposer get productId {
    final $$CatalogProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableOrderingComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPriceRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductPriceRecordsTable> {
  $$ProductPriceRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitCode =>
      $composableBuilder(column: $table.unitCode, builder: (column) => column);

  GeneratedColumn<int> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isBaseline => $composableBuilder(
    column: $table.isBaseline,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  $$CatalogProductsTableAnnotationComposer get productId {
    final $$CatalogProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPriceRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductPriceRecordsTable,
          ProductPriceRecord,
          $$ProductPriceRecordsTableFilterComposer,
          $$ProductPriceRecordsTableOrderingComposer,
          $$ProductPriceRecordsTableAnnotationComposer,
          $$ProductPriceRecordsTableCreateCompanionBuilder,
          $$ProductPriceRecordsTableUpdateCompanionBuilder,
          (ProductPriceRecord, $$ProductPriceRecordsTableReferences),
          ProductPriceRecord,
          PrefetchHooks Function({bool productId})
        > {
  $$ProductPriceRecordsTableTableManager(
    _$AppDatabase db,
    $ProductPriceRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductPriceRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductPriceRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProductPriceRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> priceMinor = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> currencyFractionDigits = const Value.absent(),
                Value<String> unitCode = const Value.absent(),
                Value<int> recordedAt = const Value.absent(),
                Value<bool> isBaseline = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
              }) => ProductPriceRecordsCompanion(
                id: id,
                productId: productId,
                priceMinor: priceMinor,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                unitCode: unitCode,
                recordedAt: recordedAt,
                isBaseline: isBaseline,
                deviceId: deviceId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String productId,
                required int priceMinor,
                required String currencyCode,
                required int currencyFractionDigits,
                required String unitCode,
                required int recordedAt,
                required bool isBaseline,
                required String deviceId,
              }) => ProductPriceRecordsCompanion.insert(
                id: id,
                productId: productId,
                priceMinor: priceMinor,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                unitCode: unitCode,
                recordedAt: recordedAt,
                isBaseline: isBaseline,
                deviceId: deviceId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductPriceRecordsTable, ProductPriceRecord>(
                    table,
                  ),
                  $$ProductPriceRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable: $$ProductPriceRecordsTableReferences
                            ._productIdTable(db),
                        referencedColumn: $$ProductPriceRecordsTableReferences
                            ._productIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ProductPriceRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductPriceRecordsTable,
      ProductPriceRecord,
      $$ProductPriceRecordsTableFilterComposer,
      $$ProductPriceRecordsTableOrderingComposer,
      $$ProductPriceRecordsTableAnnotationComposer,
      $$ProductPriceRecordsTableCreateCompanionBuilder,
      $$ProductPriceRecordsTableUpdateCompanionBuilder,
      (ProductPriceRecord, $$ProductPriceRecordsTableReferences),
      ProductPriceRecord,
      PrefetchHooks Function({bool productId})
    >;
typedef $$CatalogBarcodesTableCreateCompanionBuilder =
    CatalogBarcodesCompanion Function({
      required String id,
      required String productId,
      required String value,
      required String symbology,
      required String deviceId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$CatalogBarcodesTableUpdateCompanionBuilder =
    CatalogBarcodesCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> value,
      Value<String> symbology,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

final class $$CatalogBarcodesTableReferences
    extends
        BaseReferences<_$AppDatabase, $CatalogBarcodesTable, CatalogBarcode> {
  $$CatalogBarcodesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatalogProductsTable _productIdTable(_$AppDatabase db) => db
      .catalogProducts
      .createAlias('catalog_barcodes__product_id__catalog_products__id');

  $$CatalogProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$CatalogProductsTableTableManager(
      $_db,
      $_db.catalogProducts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CatalogBarcodesTableFilterComposer
    extends Composer<_$AppDatabase, $CatalogBarcodesTable> {
  $$CatalogBarcodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbology => $composableBuilder(
    column: $table.symbology,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );

  $$CatalogProductsTableFilterComposer get productId {
    final $$CatalogProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableFilterComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogBarcodesTableOrderingComposer
    extends Composer<_$AppDatabase, $CatalogBarcodesTable> {
  $$CatalogBarcodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbology => $composableBuilder(
    column: $table.symbology,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatalogProductsTableOrderingComposer get productId {
    final $$CatalogProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableOrderingComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogBarcodesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatalogBarcodesTable> {
  $$CatalogBarcodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get symbology =>
      $composableBuilder(column: $table.symbology, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );

  $$CatalogProductsTableAnnotationComposer get productId {
    final $$CatalogProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.catalogProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogBarcodesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogBarcodesTable,
          CatalogBarcode,
          $$CatalogBarcodesTableFilterComposer,
          $$CatalogBarcodesTableOrderingComposer,
          $$CatalogBarcodesTableAnnotationComposer,
          $$CatalogBarcodesTableCreateCompanionBuilder,
          $$CatalogBarcodesTableUpdateCompanionBuilder,
          (CatalogBarcode, $$CatalogBarcodesTableReferences),
          CatalogBarcode,
          PrefetchHooks Function({bool productId})
        > {
  $$CatalogBarcodesTableTableManager(
    _$AppDatabase db,
    $CatalogBarcodesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogBarcodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogBarcodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogBarcodesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<String> symbology = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogBarcodesCompanion(
                id: id,
                productId: productId,
                value: value,
                symbology: symbology,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String value,
                required String symbology,
                required String deviceId,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => CatalogBarcodesCompanion.insert(
                id: id,
                productId: productId,
                value: value,
                symbology: symbology,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatalogBarcodesTable, CatalogBarcode>(table),
                  $$CatalogBarcodesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable: $$CatalogBarcodesTableReferences
                            ._productIdTable(db),
                        referencedColumn: $$CatalogBarcodesTableReferences
                            ._productIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CatalogBarcodesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogBarcodesTable,
      CatalogBarcode,
      $$CatalogBarcodesTableFilterComposer,
      $$CatalogBarcodesTableOrderingComposer,
      $$CatalogBarcodesTableAnnotationComposer,
      $$CatalogBarcodesTableCreateCompanionBuilder,
      $$CatalogBarcodesTableUpdateCompanionBuilder,
      (CatalogBarcode, $$CatalogBarcodesTableReferences),
      CatalogBarcode,
      PrefetchHooks Function({bool productId})
    >;
typedef $$DiscountRulesTableCreateCompanionBuilder =
    DiscountRulesCompanion Function({
      required String id,
      required String name,
      Value<String?> couponCode,
      required String scope,
      Value<String?> targetId,
      required String kind,
      required int value,
      required String currencyCode,
      required int currencyFractionDigits,
      required int minimumSubtotalMinor,
      Value<int?> startsAt,
      Value<int?> endsAt,
      Value<bool> isActive,
      required String deviceId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$DiscountRulesTableUpdateCompanionBuilder =
    DiscountRulesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> couponCode,
      Value<String> scope,
      Value<String?> targetId,
      Value<String> kind,
      Value<int> value,
      Value<String> currencyCode,
      Value<int> currencyFractionDigits,
      Value<int> minimumSubtotalMinor,
      Value<int?> startsAt,
      Value<int?> endsAt,
      Value<bool> isActive,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

class $$DiscountRulesTableFilterComposer
    extends Composer<_$AppDatabase, $DiscountRulesTable> {
  $$DiscountRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minimumSubtotalMinor => $composableBuilder(
    column: $table.minimumSubtotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DiscountRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $DiscountRulesTable> {
  $$DiscountRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minimumSubtotalMinor => $composableBuilder(
    column: $table.minimumSubtotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DiscountRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DiscountRulesTable> {
  $$DiscountRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get minimumSubtotalMinor => $composableBuilder(
    column: $table.minimumSubtotalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<int> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );
}

class $$DiscountRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DiscountRulesTable,
          DiscountRule,
          $$DiscountRulesTableFilterComposer,
          $$DiscountRulesTableOrderingComposer,
          $$DiscountRulesTableAnnotationComposer,
          $$DiscountRulesTableCreateCompanionBuilder,
          $$DiscountRulesTableUpdateCompanionBuilder,
          (
            DiscountRule,
            BaseReferences<_$AppDatabase, $DiscountRulesTable, DiscountRule>,
          ),
          DiscountRule,
          PrefetchHooks Function()
        > {
  $$DiscountRulesTableTableManager(_$AppDatabase db, $DiscountRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DiscountRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DiscountRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DiscountRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> couponCode = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> value = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> currencyFractionDigits = const Value.absent(),
                Value<int> minimumSubtotalMinor = const Value.absent(),
                Value<int?> startsAt = const Value.absent(),
                Value<int?> endsAt = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DiscountRulesCompanion(
                id: id,
                name: name,
                couponCode: couponCode,
                scope: scope,
                targetId: targetId,
                kind: kind,
                value: value,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                minimumSubtotalMinor: minimumSubtotalMinor,
                startsAt: startsAt,
                endsAt: endsAt,
                isActive: isActive,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> couponCode = const Value.absent(),
                required String scope,
                Value<String?> targetId = const Value.absent(),
                required String kind,
                required int value,
                required String currencyCode,
                required int currencyFractionDigits,
                required int minimumSubtotalMinor,
                Value<int?> startsAt = const Value.absent(),
                Value<int?> endsAt = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required String deviceId,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => DiscountRulesCompanion.insert(
                id: id,
                name: name,
                couponCode: couponCode,
                scope: scope,
                targetId: targetId,
                kind: kind,
                value: value,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                minimumSubtotalMinor: minimumSubtotalMinor,
                startsAt: startsAt,
                endsAt: endsAt,
                isActive: isActive,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DiscountRulesTable, DiscountRule>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DiscountRulesTable,
                    DiscountRule
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DiscountRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DiscountRulesTable,
      DiscountRule,
      $$DiscountRulesTableFilterComposer,
      $$DiscountRulesTableOrderingComposer,
      $$DiscountRulesTableAnnotationComposer,
      $$DiscountRulesTableCreateCompanionBuilder,
      $$DiscountRulesTableUpdateCompanionBuilder,
      (
        DiscountRule,
        BaseReferences<_$AppDatabase, $DiscountRulesTable, DiscountRule>,
      ),
      DiscountRule,
      PrefetchHooks Function()
    >;
typedef $$TaxRuleRecordsTableCreateCompanionBuilder =
    TaxRuleRecordsCompanion Function({
      required String id,
      required String name,
      required String scope,
      Value<String?> targetId,
      required String mode,
      required int rateBasisPoints,
      Value<bool> isActive,
      required String deviceId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$TaxRuleRecordsTableUpdateCompanionBuilder =
    TaxRuleRecordsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> scope,
      Value<String?> targetId,
      Value<String> mode,
      Value<int> rateBasisPoints,
      Value<bool> isActive,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

class $$TaxRuleRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $TaxRuleRecordsTable> {
  $$TaxRuleRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rateBasisPoints => $composableBuilder(
    column: $table.rateBasisPoints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TaxRuleRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $TaxRuleRecordsTable> {
  $$TaxRuleRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rateBasisPoints => $composableBuilder(
    column: $table.rateBasisPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TaxRuleRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaxRuleRecordsTable> {
  $$TaxRuleRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get rateBasisPoints => $composableBuilder(
    column: $table.rateBasisPoints,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );
}

class $$TaxRuleRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaxRuleRecordsTable,
          TaxRuleRecord,
          $$TaxRuleRecordsTableFilterComposer,
          $$TaxRuleRecordsTableOrderingComposer,
          $$TaxRuleRecordsTableAnnotationComposer,
          $$TaxRuleRecordsTableCreateCompanionBuilder,
          $$TaxRuleRecordsTableUpdateCompanionBuilder,
          (
            TaxRuleRecord,
            BaseReferences<_$AppDatabase, $TaxRuleRecordsTable, TaxRuleRecord>,
          ),
          TaxRuleRecord,
          PrefetchHooks Function()
        > {
  $$TaxRuleRecordsTableTableManager(
    _$AppDatabase db,
    $TaxRuleRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaxRuleRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaxRuleRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaxRuleRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int> rateBasisPoints = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaxRuleRecordsCompanion(
                id: id,
                name: name,
                scope: scope,
                targetId: targetId,
                mode: mode,
                rateBasisPoints: rateBasisPoints,
                isActive: isActive,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String scope,
                Value<String?> targetId = const Value.absent(),
                required String mode,
                required int rateBasisPoints,
                Value<bool> isActive = const Value.absent(),
                required String deviceId,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => TaxRuleRecordsCompanion.insert(
                id: id,
                name: name,
                scope: scope,
                targetId: targetId,
                mode: mode,
                rateBasisPoints: rateBasisPoints,
                isActive: isActive,
                deviceId: deviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TaxRuleRecordsTable, TaxRuleRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $TaxRuleRecordsTable,
                    TaxRuleRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TaxRuleRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaxRuleRecordsTable,
      TaxRuleRecord,
      $$TaxRuleRecordsTableFilterComposer,
      $$TaxRuleRecordsTableOrderingComposer,
      $$TaxRuleRecordsTableAnnotationComposer,
      $$TaxRuleRecordsTableCreateCompanionBuilder,
      $$TaxRuleRecordsTableUpdateCompanionBuilder,
      (
        TaxRuleRecord,
        BaseReferences<_$AppDatabase, $TaxRuleRecordsTable, TaxRuleRecord>,
      ),
      TaxRuleRecord,
      PrefetchHooks Function()
    >;
typedef $$SavedDraftRecordsTableCreateCompanionBuilder =
    SavedDraftRecordsCompanion Function({
      required String id,
      required String storeId,
      required String title,
      required String state,
      required String payload,
      Value<String?> couponCode,
      required int createdAt,
      required int updatedAt,
      required int rowVersion,
      Value<int> rowid,
    });
typedef $$SavedDraftRecordsTableUpdateCompanionBuilder =
    SavedDraftRecordsCompanion Function({
      Value<String> id,
      Value<String> storeId,
      Value<String> title,
      Value<String> state,
      Value<String> payload,
      Value<String?> couponCode,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowVersion,
      Value<int> rowid,
    });

final class $$SavedDraftRecordsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SavedDraftRecordsTable,
          SavedDraftRecord
        > {
  $$SavedDraftRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $StoreProfilesTable _storeIdTable(_$AppDatabase db) => db.storeProfiles
      .createAlias('saved_draft_records__store_id__store_profiles__id');

  $$StoreProfilesTableProcessedTableManager get storeId {
    final $_column = $_itemColumn<String>('store_id')!;

    final manager = $$StoreProfilesTableTableManager(
      $_db,
      $_db.storeProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_storeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavedDraftRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedDraftRecordsTable> {
  $$SavedDraftRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );

  $$StoreProfilesTableFilterComposer get storeId {
    final $$StoreProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableFilterComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedDraftRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedDraftRecordsTable> {
  $$SavedDraftRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );

  $$StoreProfilesTableOrderingComposer get storeId {
    final $$StoreProfilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableOrderingComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedDraftRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedDraftRecordsTable> {
  $$SavedDraftRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );

  $$StoreProfilesTableAnnotationComposer get storeId {
    final $$StoreProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedDraftRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedDraftRecordsTable,
          SavedDraftRecord,
          $$SavedDraftRecordsTableFilterComposer,
          $$SavedDraftRecordsTableOrderingComposer,
          $$SavedDraftRecordsTableAnnotationComposer,
          $$SavedDraftRecordsTableCreateCompanionBuilder,
          $$SavedDraftRecordsTableUpdateCompanionBuilder,
          (SavedDraftRecord, $$SavedDraftRecordsTableReferences),
          SavedDraftRecord,
          PrefetchHooks Function({bool storeId})
        > {
  $$SavedDraftRecordsTableTableManager(
    _$AppDatabase db,
    $SavedDraftRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedDraftRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedDraftRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedDraftRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String?> couponCode = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedDraftRecordsCompanion(
                id: id,
                storeId: storeId,
                title: title,
                state: state,
                payload: payload,
                couponCode: couponCode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String storeId,
                required String title,
                required String state,
                required String payload,
                Value<String?> couponCode = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                required int rowVersion,
                Value<int> rowid = const Value.absent(),
              }) => SavedDraftRecordsCompanion.insert(
                id: id,
                storeId: storeId,
                title: title,
                state: state,
                payload: payload,
                couponCode: couponCode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowVersion: rowVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedDraftRecordsTable, SavedDraftRecord>(table),
                  $$SavedDraftRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({storeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (storeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.storeId,
                        referencedTable: $$SavedDraftRecordsTableReferences
                            ._storeIdTable(db),
                        referencedColumn: $$SavedDraftRecordsTableReferences
                            ._storeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SavedDraftRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedDraftRecordsTable,
      SavedDraftRecord,
      $$SavedDraftRecordsTableFilterComposer,
      $$SavedDraftRecordsTableOrderingComposer,
      $$SavedDraftRecordsTableAnnotationComposer,
      $$SavedDraftRecordsTableCreateCompanionBuilder,
      $$SavedDraftRecordsTableUpdateCompanionBuilder,
      (SavedDraftRecord, $$SavedDraftRecordsTableReferences),
      SavedDraftRecord,
      PrefetchHooks Function({bool storeId})
    >;
typedef $$CustomerRecordsTableCreateCompanionBuilder =
    CustomerRecordsCompanion Function({
      required String id,
      required String storeId,
      required String name,
      Value<String?> identification,
      Value<String?> address,
      Value<String?> phone,
      Value<String?> email,
      required String currencyCode,
      required int fractionDigits,
      Value<int> balanceMinor,
      required int createdAt,
      required int updatedAt,
      required int rowVersion,
      Value<int?> archivedAt,
      Value<int> rowid,
    });
typedef $$CustomerRecordsTableUpdateCompanionBuilder =
    CustomerRecordsCompanion Function({
      Value<String> id,
      Value<String> storeId,
      Value<String> name,
      Value<String?> identification,
      Value<String?> address,
      Value<String?> phone,
      Value<String?> email,
      Value<String> currencyCode,
      Value<int> fractionDigits,
      Value<int> balanceMinor,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowVersion,
      Value<int?> archivedAt,
      Value<int> rowid,
    });

final class $$CustomerRecordsTableReferences
    extends
        BaseReferences<_$AppDatabase, $CustomerRecordsTable, CustomerRecord> {
  $$CustomerRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $StoreProfilesTable _storeIdTable(_$AppDatabase db) => db.storeProfiles
      .createAlias('customer_records__store_id__store_profiles__id');

  $$StoreProfilesTableProcessedTableManager get storeId {
    final $_column = $_itemColumn<String>('store_id')!;

    final manager = $$StoreProfilesTableTableManager(
      $_db,
      $_db.storeProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_storeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SaleRecordsTable, List<SaleRecord>>
  _saleRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.saleRecords,
    aliasName: 'customer_records__id__sale_records__customer_id',
  );

  $$SaleRecordsTableProcessedTableManager get saleRecordsRefs {
    final manager = $$SaleRecordsTableTableManager(
      $_db,
      $_db.saleRecords,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_saleRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $CheckoutAttemptRecordsTable,
    List<CheckoutAttemptRecord>
  >
  _checkoutAttemptRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.checkoutAttemptRecords,
        aliasName:
            'customer_records__id__checkout_attempt_records__customer_id',
      );

  $$CheckoutAttemptRecordsTableProcessedTableManager
  get checkoutAttemptRecordsRefs {
    final manager = $$CheckoutAttemptRecordsTableTableManager(
      $_db,
      $_db.checkoutAttemptRecords,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _checkoutAttemptRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $CustomerAccountEntriesTable,
    List<CustomerAccountRow>
  >
  _customerAccountEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.customerAccountEntries,
        aliasName:
            'customer_records__id__customer_account_entries__customer_id',
      );

  $$CustomerAccountEntriesTableProcessedTableManager
  get customerAccountEntriesRefs {
    final manager = $$CustomerAccountEntriesTableTableManager(
      $_db,
      $_db.customerAccountEntries,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _customerAccountEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CustomerRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomerRecordsTable> {
  $$CustomerRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get identification => $composableBuilder(
    column: $table.identification,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fractionDigits => $composableBuilder(
    column: $table.fractionDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balanceMinor => $composableBuilder(
    column: $table.balanceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$StoreProfilesTableFilterComposer get storeId {
    final $$StoreProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableFilterComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> saleRecordsRefs(
    Expression<bool> Function($$SaleRecordsTableFilterComposer f) f,
  ) {
    final $$SaleRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableFilterComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> checkoutAttemptRecordsRefs(
    Expression<bool> Function($$CheckoutAttemptRecordsTableFilterComposer f) f,
  ) {
    final $$CheckoutAttemptRecordsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.checkoutAttemptRecords,
          getReferencedColumn: (t) => t.customerId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CheckoutAttemptRecordsTableFilterComposer(
                $db: $db,
                $table: $db.checkoutAttemptRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> customerAccountEntriesRefs(
    Expression<bool> Function($$CustomerAccountEntriesTableFilterComposer f) f,
  ) {
    final $$CustomerAccountEntriesTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.customerAccountEntries,
          getReferencedColumn: (t) => t.customerId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CustomerAccountEntriesTableFilterComposer(
                $db: $db,
                $table: $db.customerAccountEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$CustomerRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomerRecordsTable> {
  $$CustomerRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get identification => $composableBuilder(
    column: $table.identification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fractionDigits => $composableBuilder(
    column: $table.fractionDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balanceMinor => $composableBuilder(
    column: $table.balanceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$StoreProfilesTableOrderingComposer get storeId {
    final $$StoreProfilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableOrderingComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomerRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomerRecordsTable> {
  $$CustomerRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get identification => $composableBuilder(
    column: $table.identification,
    builder: (column) => column,
  );

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fractionDigits => $composableBuilder(
    column: $table.fractionDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get balanceMinor => $composableBuilder(
    column: $table.balanceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get rowVersion => $composableBuilder(
    column: $table.rowVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  $$StoreProfilesTableAnnotationComposer get storeId {
    final $$StoreProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> saleRecordsRefs<T extends Object>(
    Expression<T> Function($$SaleRecordsTableAnnotationComposer a) f,
  ) {
    final $$SaleRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> checkoutAttemptRecordsRefs<T extends Object>(
    Expression<T> Function($$CheckoutAttemptRecordsTableAnnotationComposer a) f,
  ) {
    final $$CheckoutAttemptRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.checkoutAttemptRecords,
          getReferencedColumn: (t) => t.customerId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CheckoutAttemptRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.checkoutAttemptRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> customerAccountEntriesRefs<T extends Object>(
    Expression<T> Function($$CustomerAccountEntriesTableAnnotationComposer a) f,
  ) {
    final $$CustomerAccountEntriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.customerAccountEntries,
          getReferencedColumn: (t) => t.customerId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CustomerAccountEntriesTableAnnotationComposer(
                $db: $db,
                $table: $db.customerAccountEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$CustomerRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomerRecordsTable,
          CustomerRecord,
          $$CustomerRecordsTableFilterComposer,
          $$CustomerRecordsTableOrderingComposer,
          $$CustomerRecordsTableAnnotationComposer,
          $$CustomerRecordsTableCreateCompanionBuilder,
          $$CustomerRecordsTableUpdateCompanionBuilder,
          (CustomerRecord, $$CustomerRecordsTableReferences),
          CustomerRecord,
          PrefetchHooks Function({
            bool storeId,
            bool saleRecordsRefs,
            bool checkoutAttemptRecordsRefs,
            bool customerAccountEntriesRefs,
          })
        > {
  $$CustomerRecordsTableTableManager(
    _$AppDatabase db,
    $CustomerRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomerRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomerRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomerRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> identification = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> fractionDigits = const Value.absent(),
                Value<int> balanceMinor = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowVersion = const Value.absent(),
                Value<int?> archivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomerRecordsCompanion(
                id: id,
                storeId: storeId,
                name: name,
                identification: identification,
                address: address,
                phone: phone,
                email: email,
                currencyCode: currencyCode,
                fractionDigits: fractionDigits,
                balanceMinor: balanceMinor,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowVersion: rowVersion,
                archivedAt: archivedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String storeId,
                required String name,
                Value<String?> identification = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> email = const Value.absent(),
                required String currencyCode,
                required int fractionDigits,
                Value<int> balanceMinor = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                required int rowVersion,
                Value<int?> archivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomerRecordsCompanion.insert(
                id: id,
                storeId: storeId,
                name: name,
                identification: identification,
                address: address,
                phone: phone,
                email: email,
                currencyCode: currencyCode,
                fractionDigits: fractionDigits,
                balanceMinor: balanceMinor,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowVersion: rowVersion,
                archivedAt: archivedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomerRecordsTable, CustomerRecord>(table),
                  $$CustomerRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                storeId = false,
                saleRecordsRefs = false,
                checkoutAttemptRecordsRefs = false,
                customerAccountEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (saleRecordsRefs) db.saleRecords,
                    if (checkoutAttemptRecordsRefs) db.checkoutAttemptRecords,
                    if (customerAccountEntriesRefs) db.customerAccountEntries,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (storeId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.storeId,
                            referencedTable: $$CustomerRecordsTableReferences
                                ._storeIdTable(db),
                            referencedColumn: $$CustomerRecordsTableReferences
                                ._storeIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (saleRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          CustomerRecord,
                          $CustomerRecordsTable,
                          SaleRecord,
                          $SaleRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CustomerRecordsTableReferences
                              ._saleRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CustomerRecordsTableReferences(
                                db,
                                table,
                                p0,
                              ).saleRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                      if (checkoutAttemptRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          CustomerRecord,
                          $CustomerRecordsTable,
                          CheckoutAttemptRecord,
                          $CheckoutAttemptRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CustomerRecordsTableReferences
                              ._checkoutAttemptRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CustomerRecordsTableReferences(
                                db,
                                table,
                                p0,
                              ).checkoutAttemptRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                      if (customerAccountEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          CustomerRecord,
                          $CustomerRecordsTable,
                          CustomerAccountRow,
                          $CustomerAccountEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CustomerRecordsTableReferences
                              ._customerAccountEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CustomerRecordsTableReferences(
                                db,
                                table,
                                p0,
                              ).customerAccountEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CustomerRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomerRecordsTable,
      CustomerRecord,
      $$CustomerRecordsTableFilterComposer,
      $$CustomerRecordsTableOrderingComposer,
      $$CustomerRecordsTableAnnotationComposer,
      $$CustomerRecordsTableCreateCompanionBuilder,
      $$CustomerRecordsTableUpdateCompanionBuilder,
      (CustomerRecord, $$CustomerRecordsTableReferences),
      CustomerRecord,
      PrefetchHooks Function({
        bool storeId,
        bool saleRecordsRefs,
        bool checkoutAttemptRecordsRefs,
        bool customerAccountEntriesRefs,
      })
    >;
typedef $$SaleRecordsTableCreateCompanionBuilder =
    SaleRecordsCompanion Function({
      required String id,
      required String draftId,
      required int draftVersion,
      required String storeId,
      required String deviceId,
      required int finalizedAt,
      required String packId,
      required int packVersion,
      required String currencyCode,
      required int currencyFractionDigits,
      required int orderDiscountBasisPoints,
      required int subtotalMinor,
      required int lineDiscountMinor,
      required int orderDiscountMinor,
      required int promotionDiscountMinor,
      required int includedTaxMinor,
      required int addedTaxMinor,
      required int totalMinor,
      Value<String?> promotionId,
      Value<String?> promotionName,
      Value<String?> couponCode,
      Value<String?> customerId,
      Value<String?> customerName,
      Value<int?> creditMinor,
      Value<int> rowid,
    });
typedef $$SaleRecordsTableUpdateCompanionBuilder =
    SaleRecordsCompanion Function({
      Value<String> id,
      Value<String> draftId,
      Value<int> draftVersion,
      Value<String> storeId,
      Value<String> deviceId,
      Value<int> finalizedAt,
      Value<String> packId,
      Value<int> packVersion,
      Value<String> currencyCode,
      Value<int> currencyFractionDigits,
      Value<int> orderDiscountBasisPoints,
      Value<int> subtotalMinor,
      Value<int> lineDiscountMinor,
      Value<int> orderDiscountMinor,
      Value<int> promotionDiscountMinor,
      Value<int> includedTaxMinor,
      Value<int> addedTaxMinor,
      Value<int> totalMinor,
      Value<String?> promotionId,
      Value<String?> promotionName,
      Value<String?> couponCode,
      Value<String?> customerId,
      Value<String?> customerName,
      Value<int?> creditMinor,
      Value<int> rowid,
    });

final class $$SaleRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $SaleRecordsTable, SaleRecord> {
  $$SaleRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $StoreProfilesTable _storeIdTable(_$AppDatabase db) => db.storeProfiles
      .createAlias('sale_records__store_id__store_profiles__id');

  $$StoreProfilesTableProcessedTableManager get storeId {
    final $_column = $_itemColumn<String>('store_id')!;

    final manager = $$StoreProfilesTableTableManager(
      $_db,
      $_db.storeProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_storeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CustomerRecordsTable _customerIdTable(_$AppDatabase db) => db
      .customerRecords
      .createAlias('sale_records__customer_id__customer_records__id');

  $$CustomerRecordsTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<String>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomerRecordsTableTableManager(
      $_db,
      $_db.customerRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SaleLineRecordsTable, List<SaleLineRecord>>
  _saleLineRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.saleLineRecords,
    aliasName: 'sale_records__id__sale_line_records__sale_id',
  );

  $$SaleLineRecordsTableProcessedTableManager get saleLineRecordsRefs {
    final manager = $$SaleLineRecordsTableTableManager(
      $_db,
      $_db.saleLineRecords,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _saleLineRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SalePaymentRecordsTable, List<SalePaymentRecord>>
  _salePaymentRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.salePaymentRecords,
        aliasName: 'sale_records__id__sale_payment_records__sale_id',
      );

  $$SalePaymentRecordsTableProcessedTableManager get salePaymentRecordsRefs {
    final manager = $$SalePaymentRecordsTableTableManager(
      $_db,
      $_db.salePaymentRecords,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _salePaymentRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $CustomerAccountEntriesTable,
    List<CustomerAccountRow>
  >
  _customerAccountEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.customerAccountEntries,
        aliasName: 'sale_records__id__customer_account_entries__sale_id',
      );

  $$CustomerAccountEntriesTableProcessedTableManager
  get customerAccountEntriesRefs {
    final manager = $$CustomerAccountEntriesTableTableManager(
      $_db,
      $_db.customerAccountEntries,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _customerAccountEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SaleRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SaleRecordsTable> {
  $$SaleRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get draftVersion => $composableBuilder(
    column: $table.draftVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get packVersion => $composableBuilder(
    column: $table.packVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderDiscountBasisPoints => $composableBuilder(
    column: $table.orderDiscountBasisPoints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineDiscountMinor => $composableBuilder(
    column: $table.lineDiscountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderDiscountMinor => $composableBuilder(
    column: $table.orderDiscountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get promotionDiscountMinor => $composableBuilder(
    column: $table.promotionDiscountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get includedTaxMinor => $composableBuilder(
    column: $table.includedTaxMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedTaxMinor => $composableBuilder(
    column: $table.addedTaxMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promotionId => $composableBuilder(
    column: $table.promotionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promotionName => $composableBuilder(
    column: $table.promotionName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditMinor => $composableBuilder(
    column: $table.creditMinor,
    builder: (column) => ColumnFilters(column),
  );

  $$StoreProfilesTableFilterComposer get storeId {
    final $$StoreProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableFilterComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomerRecordsTableFilterComposer get customerId {
    final $$CustomerRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableFilterComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> saleLineRecordsRefs(
    Expression<bool> Function($$SaleLineRecordsTableFilterComposer f) f,
  ) {
    final $$SaleLineRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleLineRecords,
      getReferencedColumn: (t) => t.saleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleLineRecordsTableFilterComposer(
            $db: $db,
            $table: $db.saleLineRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> salePaymentRecordsRefs(
    Expression<bool> Function($$SalePaymentRecordsTableFilterComposer f) f,
  ) {
    final $$SalePaymentRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.salePaymentRecords,
      getReferencedColumn: (t) => t.saleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SalePaymentRecordsTableFilterComposer(
            $db: $db,
            $table: $db.salePaymentRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> customerAccountEntriesRefs(
    Expression<bool> Function($$CustomerAccountEntriesTableFilterComposer f) f,
  ) {
    final $$CustomerAccountEntriesTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.customerAccountEntries,
          getReferencedColumn: (t) => t.saleId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CustomerAccountEntriesTableFilterComposer(
                $db: $db,
                $table: $db.customerAccountEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SaleRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SaleRecordsTable> {
  $$SaleRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get draftVersion => $composableBuilder(
    column: $table.draftVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get packVersion => $composableBuilder(
    column: $table.packVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderDiscountBasisPoints => $composableBuilder(
    column: $table.orderDiscountBasisPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineDiscountMinor => $composableBuilder(
    column: $table.lineDiscountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderDiscountMinor => $composableBuilder(
    column: $table.orderDiscountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get promotionDiscountMinor => $composableBuilder(
    column: $table.promotionDiscountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get includedTaxMinor => $composableBuilder(
    column: $table.includedTaxMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedTaxMinor => $composableBuilder(
    column: $table.addedTaxMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promotionId => $composableBuilder(
    column: $table.promotionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promotionName => $composableBuilder(
    column: $table.promotionName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditMinor => $composableBuilder(
    column: $table.creditMinor,
    builder: (column) => ColumnOrderings(column),
  );

  $$StoreProfilesTableOrderingComposer get storeId {
    final $$StoreProfilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableOrderingComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomerRecordsTableOrderingComposer get customerId {
    final $$CustomerRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SaleRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SaleRecordsTable> {
  $$SaleRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<int> get draftVersion => $composableBuilder(
    column: $table.draftVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => column);

  GeneratedColumn<int> get packVersion => $composableBuilder(
    column: $table.packVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currencyFractionDigits => $composableBuilder(
    column: $table.currencyFractionDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get orderDiscountBasisPoints => $composableBuilder(
    column: $table.orderDiscountBasisPoints,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lineDiscountMinor => $composableBuilder(
    column: $table.lineDiscountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get orderDiscountMinor => $composableBuilder(
    column: $table.orderDiscountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get promotionDiscountMinor => $composableBuilder(
    column: $table.promotionDiscountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get includedTaxMinor => $composableBuilder(
    column: $table.includedTaxMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get addedTaxMinor => $composableBuilder(
    column: $table.addedTaxMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promotionId => $composableBuilder(
    column: $table.promotionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promotionName => $composableBuilder(
    column: $table.promotionName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get couponCode => $composableBuilder(
    column: $table.couponCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditMinor => $composableBuilder(
    column: $table.creditMinor,
    builder: (column) => column,
  );

  $$StoreProfilesTableAnnotationComposer get storeId {
    final $$StoreProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomerRecordsTableAnnotationComposer get customerId {
    final $$CustomerRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> saleLineRecordsRefs<T extends Object>(
    Expression<T> Function($$SaleLineRecordsTableAnnotationComposer a) f,
  ) {
    final $$SaleLineRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleLineRecords,
      getReferencedColumn: (t) => t.saleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleLineRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.saleLineRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> salePaymentRecordsRefs<T extends Object>(
    Expression<T> Function($$SalePaymentRecordsTableAnnotationComposer a) f,
  ) {
    final $$SalePaymentRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.salePaymentRecords,
          getReferencedColumn: (t) => t.saleId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SalePaymentRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.salePaymentRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> customerAccountEntriesRefs<T extends Object>(
    Expression<T> Function($$CustomerAccountEntriesTableAnnotationComposer a) f,
  ) {
    final $$CustomerAccountEntriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.customerAccountEntries,
          getReferencedColumn: (t) => t.saleId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CustomerAccountEntriesTableAnnotationComposer(
                $db: $db,
                $table: $db.customerAccountEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SaleRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SaleRecordsTable,
          SaleRecord,
          $$SaleRecordsTableFilterComposer,
          $$SaleRecordsTableOrderingComposer,
          $$SaleRecordsTableAnnotationComposer,
          $$SaleRecordsTableCreateCompanionBuilder,
          $$SaleRecordsTableUpdateCompanionBuilder,
          (SaleRecord, $$SaleRecordsTableReferences),
          SaleRecord,
          PrefetchHooks Function({
            bool storeId,
            bool customerId,
            bool saleLineRecordsRefs,
            bool salePaymentRecordsRefs,
            bool customerAccountEntriesRefs,
          })
        > {
  $$SaleRecordsTableTableManager(_$AppDatabase db, $SaleRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SaleRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SaleRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SaleRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> draftId = const Value.absent(),
                Value<int> draftVersion = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> finalizedAt = const Value.absent(),
                Value<String> packId = const Value.absent(),
                Value<int> packVersion = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> currencyFractionDigits = const Value.absent(),
                Value<int> orderDiscountBasisPoints = const Value.absent(),
                Value<int> subtotalMinor = const Value.absent(),
                Value<int> lineDiscountMinor = const Value.absent(),
                Value<int> orderDiscountMinor = const Value.absent(),
                Value<int> promotionDiscountMinor = const Value.absent(),
                Value<int> includedTaxMinor = const Value.absent(),
                Value<int> addedTaxMinor = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                Value<String?> promotionId = const Value.absent(),
                Value<String?> promotionName = const Value.absent(),
                Value<String?> couponCode = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<int?> creditMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SaleRecordsCompanion(
                id: id,
                draftId: draftId,
                draftVersion: draftVersion,
                storeId: storeId,
                deviceId: deviceId,
                finalizedAt: finalizedAt,
                packId: packId,
                packVersion: packVersion,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                orderDiscountBasisPoints: orderDiscountBasisPoints,
                subtotalMinor: subtotalMinor,
                lineDiscountMinor: lineDiscountMinor,
                orderDiscountMinor: orderDiscountMinor,
                promotionDiscountMinor: promotionDiscountMinor,
                includedTaxMinor: includedTaxMinor,
                addedTaxMinor: addedTaxMinor,
                totalMinor: totalMinor,
                promotionId: promotionId,
                promotionName: promotionName,
                couponCode: couponCode,
                customerId: customerId,
                customerName: customerName,
                creditMinor: creditMinor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String draftId,
                required int draftVersion,
                required String storeId,
                required String deviceId,
                required int finalizedAt,
                required String packId,
                required int packVersion,
                required String currencyCode,
                required int currencyFractionDigits,
                required int orderDiscountBasisPoints,
                required int subtotalMinor,
                required int lineDiscountMinor,
                required int orderDiscountMinor,
                required int promotionDiscountMinor,
                required int includedTaxMinor,
                required int addedTaxMinor,
                required int totalMinor,
                Value<String?> promotionId = const Value.absent(),
                Value<String?> promotionName = const Value.absent(),
                Value<String?> couponCode = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<int?> creditMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SaleRecordsCompanion.insert(
                id: id,
                draftId: draftId,
                draftVersion: draftVersion,
                storeId: storeId,
                deviceId: deviceId,
                finalizedAt: finalizedAt,
                packId: packId,
                packVersion: packVersion,
                currencyCode: currencyCode,
                currencyFractionDigits: currencyFractionDigits,
                orderDiscountBasisPoints: orderDiscountBasisPoints,
                subtotalMinor: subtotalMinor,
                lineDiscountMinor: lineDiscountMinor,
                orderDiscountMinor: orderDiscountMinor,
                promotionDiscountMinor: promotionDiscountMinor,
                includedTaxMinor: includedTaxMinor,
                addedTaxMinor: addedTaxMinor,
                totalMinor: totalMinor,
                promotionId: promotionId,
                promotionName: promotionName,
                couponCode: couponCode,
                customerId: customerId,
                customerName: customerName,
                creditMinor: creditMinor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SaleRecordsTable, SaleRecord>(table),
                  $$SaleRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                storeId = false,
                customerId = false,
                saleLineRecordsRefs = false,
                salePaymentRecordsRefs = false,
                customerAccountEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (saleLineRecordsRefs) db.saleLineRecords,
                    if (salePaymentRecordsRefs) db.salePaymentRecords,
                    if (customerAccountEntriesRefs) db.customerAccountEntries,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (storeId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.storeId,
                            referencedTable: $$SaleRecordsTableReferences
                                ._storeIdTable(db),
                            referencedColumn: $$SaleRecordsTableReferences
                                ._storeIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (customerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.customerId,
                            referencedTable: $$SaleRecordsTableReferences
                                ._customerIdTable(db),
                            referencedColumn: $$SaleRecordsTableReferences
                                ._customerIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (saleLineRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          SaleRecord,
                          $SaleRecordsTable,
                          SaleLineRecord,
                          $SaleLineRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SaleRecordsTableReferences
                              ._saleLineRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SaleRecordsTableReferences(
                                db,
                                table,
                                p0,
                              ).saleLineRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sale_id',
                          typedResults: items,
                        ),
                      if (salePaymentRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          SaleRecord,
                          $SaleRecordsTable,
                          SalePaymentRecord,
                          $SalePaymentRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SaleRecordsTableReferences
                              ._salePaymentRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SaleRecordsTableReferences(
                                db,
                                table,
                                p0,
                              ).salePaymentRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sale_id',
                          typedResults: items,
                        ),
                      if (customerAccountEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          SaleRecord,
                          $SaleRecordsTable,
                          CustomerAccountRow,
                          $CustomerAccountEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SaleRecordsTableReferences
                              ._customerAccountEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SaleRecordsTableReferences(
                                db,
                                table,
                                p0,
                              ).customerAccountEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sale_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SaleRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SaleRecordsTable,
      SaleRecord,
      $$SaleRecordsTableFilterComposer,
      $$SaleRecordsTableOrderingComposer,
      $$SaleRecordsTableAnnotationComposer,
      $$SaleRecordsTableCreateCompanionBuilder,
      $$SaleRecordsTableUpdateCompanionBuilder,
      (SaleRecord, $$SaleRecordsTableReferences),
      SaleRecord,
      PrefetchHooks Function({
        bool storeId,
        bool customerId,
        bool saleLineRecordsRefs,
        bool salePaymentRecordsRefs,
        bool customerAccountEntriesRefs,
      })
    >;
typedef $$SaleLineRecordsTableCreateCompanionBuilder =
    SaleLineRecordsCompanion Function({
      required String saleId,
      required int position,
      required String productId,
      required String name,
      Value<String?> categoryId,
      required String unitCode,
      required int quantity,
      required int unitPriceMinor,
      Value<int?> unitCostMinor,
      required int grossMinor,
      required int lineDiscountBasisPoints,
      required int lineDiscountMinor,
      required int orderDiscountMinor,
      required int promotionDiscountMinor,
      Value<String?> taxId,
      Value<String?> taxName,
      Value<String?> taxMode,
      Value<int?> taxRateBasisPoints,
      required int taxMinor,
      required int totalMinor,
      Value<int> rowid,
    });
typedef $$SaleLineRecordsTableUpdateCompanionBuilder =
    SaleLineRecordsCompanion Function({
      Value<String> saleId,
      Value<int> position,
      Value<String> productId,
      Value<String> name,
      Value<String?> categoryId,
      Value<String> unitCode,
      Value<int> quantity,
      Value<int> unitPriceMinor,
      Value<int?> unitCostMinor,
      Value<int> grossMinor,
      Value<int> lineDiscountBasisPoints,
      Value<int> lineDiscountMinor,
      Value<int> orderDiscountMinor,
      Value<int> promotionDiscountMinor,
      Value<String?> taxId,
      Value<String?> taxName,
      Value<String?> taxMode,
      Value<int?> taxRateBasisPoints,
      Value<int> taxMinor,
      Value<int> totalMinor,
      Value<int> rowid,
    });

final class $$SaleLineRecordsTableReferences
    extends
        BaseReferences<_$AppDatabase, $SaleLineRecordsTable, SaleLineRecord> {
  $$SaleLineRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SaleRecordsTable _saleIdTable(_$AppDatabase db) => db.saleRecords
      .createAlias('sale_line_records__sale_id__sale_records__id');

  $$SaleRecordsTableProcessedTableManager get saleId {
    final $_column = $_itemColumn<String>('sale_id')!;

    final manager = $$SaleRecordsTableTableManager(
      $_db,
      $_db.saleRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SaleLineRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SaleLineRecordsTable> {
  $$SaleLineRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grossMinor => $composableBuilder(
    column: $table.grossMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineDiscountBasisPoints => $composableBuilder(
    column: $table.lineDiscountBasisPoints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineDiscountMinor => $composableBuilder(
    column: $table.lineDiscountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderDiscountMinor => $composableBuilder(
    column: $table.orderDiscountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get promotionDiscountMinor => $composableBuilder(
    column: $table.promotionDiscountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taxId => $composableBuilder(
    column: $table.taxId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taxName => $composableBuilder(
    column: $table.taxName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taxMode => $composableBuilder(
    column: $table.taxMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxRateBasisPoints => $composableBuilder(
    column: $table.taxRateBasisPoints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxMinor => $composableBuilder(
    column: $table.taxMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnFilters(column),
  );

  $$SaleRecordsTableFilterComposer get saleId {
    final $$SaleRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableFilterComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SaleLineRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SaleLineRecordsTable> {
  $$SaleLineRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitCode => $composableBuilder(
    column: $table.unitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grossMinor => $composableBuilder(
    column: $table.grossMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineDiscountBasisPoints => $composableBuilder(
    column: $table.lineDiscountBasisPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineDiscountMinor => $composableBuilder(
    column: $table.lineDiscountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderDiscountMinor => $composableBuilder(
    column: $table.orderDiscountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get promotionDiscountMinor => $composableBuilder(
    column: $table.promotionDiscountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taxId => $composableBuilder(
    column: $table.taxId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taxName => $composableBuilder(
    column: $table.taxName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taxMode => $composableBuilder(
    column: $table.taxMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxRateBasisPoints => $composableBuilder(
    column: $table.taxRateBasisPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxMinor => $composableBuilder(
    column: $table.taxMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  $$SaleRecordsTableOrderingComposer get saleId {
    final $$SaleRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SaleLineRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SaleLineRecordsTable> {
  $$SaleLineRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitCode =>
      $composableBuilder(column: $table.unitCode, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get grossMinor => $composableBuilder(
    column: $table.grossMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lineDiscountBasisPoints => $composableBuilder(
    column: $table.lineDiscountBasisPoints,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lineDiscountMinor => $composableBuilder(
    column: $table.lineDiscountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get orderDiscountMinor => $composableBuilder(
    column: $table.orderDiscountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get promotionDiscountMinor => $composableBuilder(
    column: $table.promotionDiscountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get taxId =>
      $composableBuilder(column: $table.taxId, builder: (column) => column);

  GeneratedColumn<String> get taxName =>
      $composableBuilder(column: $table.taxName, builder: (column) => column);

  GeneratedColumn<String> get taxMode =>
      $composableBuilder(column: $table.taxMode, builder: (column) => column);

  GeneratedColumn<int> get taxRateBasisPoints => $composableBuilder(
    column: $table.taxRateBasisPoints,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxMinor =>
      $composableBuilder(column: $table.taxMinor, builder: (column) => column);

  GeneratedColumn<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => column,
  );

  $$SaleRecordsTableAnnotationComposer get saleId {
    final $$SaleRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SaleLineRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SaleLineRecordsTable,
          SaleLineRecord,
          $$SaleLineRecordsTableFilterComposer,
          $$SaleLineRecordsTableOrderingComposer,
          $$SaleLineRecordsTableAnnotationComposer,
          $$SaleLineRecordsTableCreateCompanionBuilder,
          $$SaleLineRecordsTableUpdateCompanionBuilder,
          (SaleLineRecord, $$SaleLineRecordsTableReferences),
          SaleLineRecord,
          PrefetchHooks Function({bool saleId})
        > {
  $$SaleLineRecordsTableTableManager(
    _$AppDatabase db,
    $SaleLineRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SaleLineRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SaleLineRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SaleLineRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> saleId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> unitCode = const Value.absent(),
                Value<int> quantity = const Value.absent(),
                Value<int> unitPriceMinor = const Value.absent(),
                Value<int?> unitCostMinor = const Value.absent(),
                Value<int> grossMinor = const Value.absent(),
                Value<int> lineDiscountBasisPoints = const Value.absent(),
                Value<int> lineDiscountMinor = const Value.absent(),
                Value<int> orderDiscountMinor = const Value.absent(),
                Value<int> promotionDiscountMinor = const Value.absent(),
                Value<String?> taxId = const Value.absent(),
                Value<String?> taxName = const Value.absent(),
                Value<String?> taxMode = const Value.absent(),
                Value<int?> taxRateBasisPoints = const Value.absent(),
                Value<int> taxMinor = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SaleLineRecordsCompanion(
                saleId: saleId,
                position: position,
                productId: productId,
                name: name,
                categoryId: categoryId,
                unitCode: unitCode,
                quantity: quantity,
                unitPriceMinor: unitPriceMinor,
                unitCostMinor: unitCostMinor,
                grossMinor: grossMinor,
                lineDiscountBasisPoints: lineDiscountBasisPoints,
                lineDiscountMinor: lineDiscountMinor,
                orderDiscountMinor: orderDiscountMinor,
                promotionDiscountMinor: promotionDiscountMinor,
                taxId: taxId,
                taxName: taxName,
                taxMode: taxMode,
                taxRateBasisPoints: taxRateBasisPoints,
                taxMinor: taxMinor,
                totalMinor: totalMinor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String saleId,
                required int position,
                required String productId,
                required String name,
                Value<String?> categoryId = const Value.absent(),
                required String unitCode,
                required int quantity,
                required int unitPriceMinor,
                Value<int?> unitCostMinor = const Value.absent(),
                required int grossMinor,
                required int lineDiscountBasisPoints,
                required int lineDiscountMinor,
                required int orderDiscountMinor,
                required int promotionDiscountMinor,
                Value<String?> taxId = const Value.absent(),
                Value<String?> taxName = const Value.absent(),
                Value<String?> taxMode = const Value.absent(),
                Value<int?> taxRateBasisPoints = const Value.absent(),
                required int taxMinor,
                required int totalMinor,
                Value<int> rowid = const Value.absent(),
              }) => SaleLineRecordsCompanion.insert(
                saleId: saleId,
                position: position,
                productId: productId,
                name: name,
                categoryId: categoryId,
                unitCode: unitCode,
                quantity: quantity,
                unitPriceMinor: unitPriceMinor,
                unitCostMinor: unitCostMinor,
                grossMinor: grossMinor,
                lineDiscountBasisPoints: lineDiscountBasisPoints,
                lineDiscountMinor: lineDiscountMinor,
                orderDiscountMinor: orderDiscountMinor,
                promotionDiscountMinor: promotionDiscountMinor,
                taxId: taxId,
                taxName: taxName,
                taxMode: taxMode,
                taxRateBasisPoints: taxRateBasisPoints,
                taxMinor: taxMinor,
                totalMinor: totalMinor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SaleLineRecordsTable, SaleLineRecord>(table),
                  $$SaleLineRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({saleId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$SaleLineRecordsTableReferences
                            ._saleIdTable(db),
                        referencedColumn: $$SaleLineRecordsTableReferences
                            ._saleIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SaleLineRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SaleLineRecordsTable,
      SaleLineRecord,
      $$SaleLineRecordsTableFilterComposer,
      $$SaleLineRecordsTableOrderingComposer,
      $$SaleLineRecordsTableAnnotationComposer,
      $$SaleLineRecordsTableCreateCompanionBuilder,
      $$SaleLineRecordsTableUpdateCompanionBuilder,
      (SaleLineRecord, $$SaleLineRecordsTableReferences),
      SaleLineRecord,
      PrefetchHooks Function({bool saleId})
    >;
typedef $$SalePaymentRecordsTableCreateCompanionBuilder =
    SalePaymentRecordsCompanion Function({
      required String saleId,
      required int position,
      required String kind,
      required int appliedMinor,
      required int receivedMinor,
      required int changeMinor,
      Value<String?> reference,
      Value<int> rowid,
    });
typedef $$SalePaymentRecordsTableUpdateCompanionBuilder =
    SalePaymentRecordsCompanion Function({
      Value<String> saleId,
      Value<int> position,
      Value<String> kind,
      Value<int> appliedMinor,
      Value<int> receivedMinor,
      Value<int> changeMinor,
      Value<String?> reference,
      Value<int> rowid,
    });

final class $$SalePaymentRecordsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SalePaymentRecordsTable,
          SalePaymentRecord
        > {
  $$SalePaymentRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SaleRecordsTable _saleIdTable(_$AppDatabase db) => db.saleRecords
      .createAlias('sale_payment_records__sale_id__sale_records__id');

  $$SaleRecordsTableProcessedTableManager get saleId {
    final $_column = $_itemColumn<String>('sale_id')!;

    final manager = $$SaleRecordsTableTableManager(
      $_db,
      $_db.saleRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SalePaymentRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SalePaymentRecordsTable> {
  $$SalePaymentRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get appliedMinor => $composableBuilder(
    column: $table.appliedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedMinor => $composableBuilder(
    column: $table.receivedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get changeMinor => $composableBuilder(
    column: $table.changeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  $$SaleRecordsTableFilterComposer get saleId {
    final $$SaleRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableFilterComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SalePaymentRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SalePaymentRecordsTable> {
  $$SalePaymentRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get appliedMinor => $composableBuilder(
    column: $table.appliedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedMinor => $composableBuilder(
    column: $table.receivedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get changeMinor => $composableBuilder(
    column: $table.changeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  $$SaleRecordsTableOrderingComposer get saleId {
    final $$SaleRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SalePaymentRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SalePaymentRecordsTable> {
  $$SalePaymentRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get appliedMinor => $composableBuilder(
    column: $table.appliedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedMinor => $composableBuilder(
    column: $table.receivedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get changeMinor => $composableBuilder(
    column: $table.changeMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  $$SaleRecordsTableAnnotationComposer get saleId {
    final $$SaleRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SalePaymentRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SalePaymentRecordsTable,
          SalePaymentRecord,
          $$SalePaymentRecordsTableFilterComposer,
          $$SalePaymentRecordsTableOrderingComposer,
          $$SalePaymentRecordsTableAnnotationComposer,
          $$SalePaymentRecordsTableCreateCompanionBuilder,
          $$SalePaymentRecordsTableUpdateCompanionBuilder,
          (SalePaymentRecord, $$SalePaymentRecordsTableReferences),
          SalePaymentRecord,
          PrefetchHooks Function({bool saleId})
        > {
  $$SalePaymentRecordsTableTableManager(
    _$AppDatabase db,
    $SalePaymentRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SalePaymentRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SalePaymentRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SalePaymentRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> saleId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> appliedMinor = const Value.absent(),
                Value<int> receivedMinor = const Value.absent(),
                Value<int> changeMinor = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SalePaymentRecordsCompanion(
                saleId: saleId,
                position: position,
                kind: kind,
                appliedMinor: appliedMinor,
                receivedMinor: receivedMinor,
                changeMinor: changeMinor,
                reference: reference,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String saleId,
                required int position,
                required String kind,
                required int appliedMinor,
                required int receivedMinor,
                required int changeMinor,
                Value<String?> reference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SalePaymentRecordsCompanion.insert(
                saleId: saleId,
                position: position,
                kind: kind,
                appliedMinor: appliedMinor,
                receivedMinor: receivedMinor,
                changeMinor: changeMinor,
                reference: reference,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SalePaymentRecordsTable, SalePaymentRecord>(
                    table,
                  ),
                  $$SalePaymentRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({saleId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$SalePaymentRecordsTableReferences
                            ._saleIdTable(db),
                        referencedColumn: $$SalePaymentRecordsTableReferences
                            ._saleIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SalePaymentRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SalePaymentRecordsTable,
      SalePaymentRecord,
      $$SalePaymentRecordsTableFilterComposer,
      $$SalePaymentRecordsTableOrderingComposer,
      $$SalePaymentRecordsTableAnnotationComposer,
      $$SalePaymentRecordsTableCreateCompanionBuilder,
      $$SalePaymentRecordsTableUpdateCompanionBuilder,
      (SalePaymentRecord, $$SalePaymentRecordsTableReferences),
      SalePaymentRecord,
      PrefetchHooks Function({bool saleId})
    >;
typedef $$CheckoutAttemptRecordsTableCreateCompanionBuilder =
    CheckoutAttemptRecordsCompanion Function({
      required String id,
      required String storeId,
      required String draftId,
      required String state,
      Value<String?> replacesId,
      required String payload,
      Value<String?> customerId,
      Value<String?> customerName,
      Value<int?> creditMinor,
      required int confirmedCount,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$CheckoutAttemptRecordsTableUpdateCompanionBuilder =
    CheckoutAttemptRecordsCompanion Function({
      Value<String> id,
      Value<String> storeId,
      Value<String> draftId,
      Value<String> state,
      Value<String?> replacesId,
      Value<String> payload,
      Value<String?> customerId,
      Value<String?> customerName,
      Value<int?> creditMinor,
      Value<int> confirmedCount,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$CheckoutAttemptRecordsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CheckoutAttemptRecordsTable,
          CheckoutAttemptRecord
        > {
  $$CheckoutAttemptRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $StoreProfilesTable _storeIdTable(_$AppDatabase db) => db.storeProfiles
      .createAlias('checkout_attempt_records__store_id__store_profiles__id');

  $$StoreProfilesTableProcessedTableManager get storeId {
    final $_column = $_itemColumn<String>('store_id')!;

    final manager = $$StoreProfilesTableTableManager(
      $_db,
      $_db.storeProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_storeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CustomerRecordsTable _customerIdTable(_$AppDatabase db) =>
      db.customerRecords.createAlias(
        'checkout_attempt_records__customer_id__customer_records__id',
      );

  $$CustomerRecordsTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<String>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomerRecordsTableTableManager(
      $_db,
      $_db.customerRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CheckoutAttemptRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $CheckoutAttemptRecordsTable> {
  $$CheckoutAttemptRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replacesId => $composableBuilder(
    column: $table.replacesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditMinor => $composableBuilder(
    column: $table.creditMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmedCount => $composableBuilder(
    column: $table.confirmedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$StoreProfilesTableFilterComposer get storeId {
    final $$StoreProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableFilterComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomerRecordsTableFilterComposer get customerId {
    final $$CustomerRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableFilterComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CheckoutAttemptRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckoutAttemptRecordsTable> {
  $$CheckoutAttemptRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replacesId => $composableBuilder(
    column: $table.replacesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditMinor => $composableBuilder(
    column: $table.creditMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmedCount => $composableBuilder(
    column: $table.confirmedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$StoreProfilesTableOrderingComposer get storeId {
    final $$StoreProfilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableOrderingComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomerRecordsTableOrderingComposer get customerId {
    final $$CustomerRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CheckoutAttemptRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckoutAttemptRecordsTable> {
  $$CheckoutAttemptRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get replacesId => $composableBuilder(
    column: $table.replacesId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditMinor => $composableBuilder(
    column: $table.creditMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confirmedCount => $composableBuilder(
    column: $table.confirmedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$StoreProfilesTableAnnotationComposer get storeId {
    final $$StoreProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.storeId,
      referencedTable: $db.storeProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StoreProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.storeProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomerRecordsTableAnnotationComposer get customerId {
    final $$CustomerRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CheckoutAttemptRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckoutAttemptRecordsTable,
          CheckoutAttemptRecord,
          $$CheckoutAttemptRecordsTableFilterComposer,
          $$CheckoutAttemptRecordsTableOrderingComposer,
          $$CheckoutAttemptRecordsTableAnnotationComposer,
          $$CheckoutAttemptRecordsTableCreateCompanionBuilder,
          $$CheckoutAttemptRecordsTableUpdateCompanionBuilder,
          (CheckoutAttemptRecord, $$CheckoutAttemptRecordsTableReferences),
          CheckoutAttemptRecord,
          PrefetchHooks Function({bool storeId, bool customerId})
        > {
  $$CheckoutAttemptRecordsTableTableManager(
    _$AppDatabase db,
    $CheckoutAttemptRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckoutAttemptRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CheckoutAttemptRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CheckoutAttemptRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<String> draftId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> replacesId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<int?> creditMinor = const Value.absent(),
                Value<int> confirmedCount = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckoutAttemptRecordsCompanion(
                id: id,
                storeId: storeId,
                draftId: draftId,
                state: state,
                replacesId: replacesId,
                payload: payload,
                customerId: customerId,
                customerName: customerName,
                creditMinor: creditMinor,
                confirmedCount: confirmedCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String storeId,
                required String draftId,
                required String state,
                Value<String?> replacesId = const Value.absent(),
                required String payload,
                Value<String?> customerId = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<int?> creditMinor = const Value.absent(),
                required int confirmedCount,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CheckoutAttemptRecordsCompanion.insert(
                id: id,
                storeId: storeId,
                draftId: draftId,
                state: state,
                replacesId: replacesId,
                payload: payload,
                customerId: customerId,
                customerName: customerName,
                creditMinor: creditMinor,
                confirmedCount: confirmedCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CheckoutAttemptRecordsTable,
                    CheckoutAttemptRecord
                  >(table),
                  $$CheckoutAttemptRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({storeId = false, customerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (storeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.storeId,
                        referencedTable: $$CheckoutAttemptRecordsTableReferences
                            ._storeIdTable(db),
                        referencedColumn:
                            $$CheckoutAttemptRecordsTableReferences
                                ._storeIdTable(db)
                                .id,
                      ) as T;
                    }
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $$CheckoutAttemptRecordsTableReferences
                            ._customerIdTable(db),
                        referencedColumn:
                            $$CheckoutAttemptRecordsTableReferences
                                ._customerIdTable(db)
                                .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CheckoutAttemptRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckoutAttemptRecordsTable,
      CheckoutAttemptRecord,
      $$CheckoutAttemptRecordsTableFilterComposer,
      $$CheckoutAttemptRecordsTableOrderingComposer,
      $$CheckoutAttemptRecordsTableAnnotationComposer,
      $$CheckoutAttemptRecordsTableCreateCompanionBuilder,
      $$CheckoutAttemptRecordsTableUpdateCompanionBuilder,
      (CheckoutAttemptRecord, $$CheckoutAttemptRecordsTableReferences),
      CheckoutAttemptRecord,
      PrefetchHooks Function({bool storeId, bool customerId})
    >;
typedef $$CustomerAccountEntriesTableCreateCompanionBuilder =
    CustomerAccountEntriesCompanion Function({
      required String id,
      required String customerId,
      Value<String?> saleId,
      required String kind,
      required int amountMinor,
      required int balanceAfterMinor,
      required int sequence,
      Value<String?> note,
      required String deviceId,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$CustomerAccountEntriesTableUpdateCompanionBuilder =
    CustomerAccountEntriesCompanion Function({
      Value<String> id,
      Value<String> customerId,
      Value<String?> saleId,
      Value<String> kind,
      Value<int> amountMinor,
      Value<int> balanceAfterMinor,
      Value<int> sequence,
      Value<String?> note,
      Value<String> deviceId,
      Value<int> createdAt,
      Value<int> rowid,
    });

final class $$CustomerAccountEntriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CustomerAccountEntriesTable,
          CustomerAccountRow
        > {
  $$CustomerAccountEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CustomerRecordsTable _customerIdTable(_$AppDatabase db) =>
      db.customerRecords.createAlias(
        'customer_account_entries__customer_id__customer_records__id',
      );

  $$CustomerRecordsTableProcessedTableManager get customerId {
    final $_column = $_itemColumn<String>('customer_id')!;

    final manager = $$CustomerRecordsTableTableManager(
      $_db,
      $_db.customerRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SaleRecordsTable _saleIdTable(_$AppDatabase db) => db.saleRecords
      .createAlias('customer_account_entries__sale_id__sale_records__id');

  $$SaleRecordsTableProcessedTableManager? get saleId {
    final $_column = $_itemColumn<String>('sale_id');
    if ($_column == null) return null;
    final manager = $$SaleRecordsTableTableManager(
      $_db,
      $_db.saleRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CustomerAccountEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CustomerAccountEntriesTable> {
  $$CustomerAccountEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balanceAfterMinor => $composableBuilder(
    column: $table.balanceAfterMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CustomerRecordsTableFilterComposer get customerId {
    final $$CustomerRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableFilterComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SaleRecordsTableFilterComposer get saleId {
    final $$SaleRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableFilterComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomerAccountEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomerAccountEntriesTable> {
  $$CustomerAccountEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balanceAfterMinor => $composableBuilder(
    column: $table.balanceAfterMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CustomerRecordsTableOrderingComposer get customerId {
    final $$CustomerRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SaleRecordsTableOrderingComposer get saleId {
    final $$SaleRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomerAccountEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomerAccountEntriesTable> {
  $$CustomerAccountEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get balanceAfterMinor => $composableBuilder(
    column: $table.balanceAfterMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CustomerRecordsTableAnnotationComposer get customerId {
    final $$CustomerRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customerRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomerRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.customerRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SaleRecordsTableAnnotationComposer get saleId {
    final $$SaleRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.saleRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SaleRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.saleRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomerAccountEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomerAccountEntriesTable,
          CustomerAccountRow,
          $$CustomerAccountEntriesTableFilterComposer,
          $$CustomerAccountEntriesTableOrderingComposer,
          $$CustomerAccountEntriesTableAnnotationComposer,
          $$CustomerAccountEntriesTableCreateCompanionBuilder,
          $$CustomerAccountEntriesTableUpdateCompanionBuilder,
          (CustomerAccountRow, $$CustomerAccountEntriesTableReferences),
          CustomerAccountRow,
          PrefetchHooks Function({bool customerId, bool saleId})
        > {
  $$CustomerAccountEntriesTableTableManager(
    _$AppDatabase db,
    $CustomerAccountEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomerAccountEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CustomerAccountEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CustomerAccountEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String?> saleId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> balanceAfterMinor = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomerAccountEntriesCompanion(
                id: id,
                customerId: customerId,
                saleId: saleId,
                kind: kind,
                amountMinor: amountMinor,
                balanceAfterMinor: balanceAfterMinor,
                sequence: sequence,
                note: note,
                deviceId: deviceId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String customerId,
                Value<String?> saleId = const Value.absent(),
                required String kind,
                required int amountMinor,
                required int balanceAfterMinor,
                required int sequence,
                Value<String?> note = const Value.absent(),
                required String deviceId,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomerAccountEntriesCompanion.insert(
                id: id,
                customerId: customerId,
                saleId: saleId,
                kind: kind,
                amountMinor: amountMinor,
                balanceAfterMinor: balanceAfterMinor,
                sequence: sequence,
                note: note,
                deviceId: deviceId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomerAccountEntriesTable, CustomerAccountRow>(
                    table,
                  ),
                  $$CustomerAccountEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({customerId = false, saleId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $$CustomerAccountEntriesTableReferences
                            ._customerIdTable(db),
                        referencedColumn:
                            $$CustomerAccountEntriesTableReferences
                                ._customerIdTable(db)
                                .id,
                      ) as T;
                    }
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$CustomerAccountEntriesTableReferences
                            ._saleIdTable(db),
                        referencedColumn:
                            $$CustomerAccountEntriesTableReferences
                                ._saleIdTable(db)
                                .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CustomerAccountEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomerAccountEntriesTable,
      CustomerAccountRow,
      $$CustomerAccountEntriesTableFilterComposer,
      $$CustomerAccountEntriesTableOrderingComposer,
      $$CustomerAccountEntriesTableAnnotationComposer,
      $$CustomerAccountEntriesTableCreateCompanionBuilder,
      $$CustomerAccountEntriesTableUpdateCompanionBuilder,
      (CustomerAccountRow, $$CustomerAccountEntriesTableReferences),
      CustomerAccountRow,
      PrefetchHooks Function({bool customerId, bool saleId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$StoreProfilesTableTableManager get storeProfiles =>
      $$StoreProfilesTableTableManager(_db, _db.storeProfiles);
  $$CatalogCategoriesTableTableManager get catalogCategories =>
      $$CatalogCategoriesTableTableManager(_db, _db.catalogCategories);
  $$CatalogProductsTableTableManager get catalogProducts =>
      $$CatalogProductsTableTableManager(_db, _db.catalogProducts);
  $$ProductCostRecordsTableTableManager get productCostRecords =>
      $$ProductCostRecordsTableTableManager(_db, _db.productCostRecords);
  $$ProductPriceRecordsTableTableManager get productPriceRecords =>
      $$ProductPriceRecordsTableTableManager(_db, _db.productPriceRecords);
  $$CatalogBarcodesTableTableManager get catalogBarcodes =>
      $$CatalogBarcodesTableTableManager(_db, _db.catalogBarcodes);
  $$DiscountRulesTableTableManager get discountRules =>
      $$DiscountRulesTableTableManager(_db, _db.discountRules);
  $$TaxRuleRecordsTableTableManager get taxRuleRecords =>
      $$TaxRuleRecordsTableTableManager(_db, _db.taxRuleRecords);
  $$SavedDraftRecordsTableTableManager get savedDraftRecords =>
      $$SavedDraftRecordsTableTableManager(_db, _db.savedDraftRecords);
  $$CustomerRecordsTableTableManager get customerRecords =>
      $$CustomerRecordsTableTableManager(_db, _db.customerRecords);
  $$SaleRecordsTableTableManager get saleRecords =>
      $$SaleRecordsTableTableManager(_db, _db.saleRecords);
  $$SaleLineRecordsTableTableManager get saleLineRecords =>
      $$SaleLineRecordsTableTableManager(_db, _db.saleLineRecords);
  $$SalePaymentRecordsTableTableManager get salePaymentRecords =>
      $$SalePaymentRecordsTableTableManager(_db, _db.salePaymentRecords);
  $$CheckoutAttemptRecordsTableTableManager get checkoutAttemptRecords =>
      $$CheckoutAttemptRecordsTableTableManager(
        _db,
        _db.checkoutAttemptRecords,
      );
  $$CustomerAccountEntriesTableTableManager get customerAccountEntries =>
      $$CustomerAccountEntriesTableTableManager(
        _db,
        _db.customerAccountEntries,
      );
}
