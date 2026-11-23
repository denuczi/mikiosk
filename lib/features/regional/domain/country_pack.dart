import '../../../core/domain/money.dart';

/// Validated snapshot of one versioned, data-only regional configuration.
/// Fiscal integrations must never be implicitly enabled by this model.
final class CountryPack {
  CountryPack({
    required this.id,
    required this.version,
    required this.locale,
    required this.currency,
    required this.cashRoundingMinorUnits,
    required this.fiscalMode,
  });

  factory CountryPack.fromJson(Map<String, Object?> json) {
    final schemaVersion = json['schemaVersion'];
    if (schemaVersion != 1) {
      throw FormatException('Unsupported country pack schema: $schemaVersion');
    }
    final id = _requireString(json, 'id');
    final version = _requirePositiveInt(json, 'version');
    final locale = _requireString(json, 'locale');
    if (!RegExp(r'^[a-z]{2}(?:[-_][A-Z]{2})?$').hasMatch(locale)) {
      throw FormatException('Invalid country pack locale: $locale');
    }
    final currencyJson = _requireMap(json, 'currency');
    final currency = Currency(
      _requireString(currencyJson, 'code'),
      _requireInt(currencyJson, 'fractionDigits'),
    );
    final receipt = _requireMap(json, 'receipt');
    final mode = _requireString(receipt, 'fiscalMode');
    if (mode != 'non_fiscal') {
      throw const FormatException(
        'Fiscal packs require a separately audited adapter',
      );
    }
    final rounding = _requirePositiveInt(json, 'cashRoundingMinorUnits');
    final taxes = json['taxes'];
    if (taxes is! List<Object?> || taxes.isNotEmpty) {
      throw const FormatException(
        'Taxes are not supported in foundation pack v1',
      );
    }
    return CountryPack(
      id: id,
      version: version,
      locale: locale,
      currency: currency,
      cashRoundingMinorUnits: rounding,
      fiscalMode: mode,
    );
  }

  final String id;
  final int version;
  final String locale;
  final Currency currency;
  final int cashRoundingMinorUnits;
  final String fiscalMode;

  static String _requireString(Map<String, Object?> data, String key) {
    final value = data[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Country pack field $key must be a string');
    }
    return value;
  }

  static int _requireInt(Map<String, Object?> data, String key) {
    final value = data[key];
    if (value is! int) {
      throw FormatException('Country pack field $key must be an integer');
    }
    return value;
  }

  static int _requirePositiveInt(Map<String, Object?> data, String key) {
    final value = _requireInt(data, key);
    if (value <= 0) {
      throw FormatException('Country pack field $key must be positive');
    }
    return value;
  }

  static Map<String, Object?> _requireMap(
    Map<String, Object?> data,
    String key,
  ) {
    final value = data[key];
    if (value is! Map<String, Object?>) {
      throw FormatException('Country pack field $key must be an object');
    }
    return value;
  }
}
