import 'receipt_preferences.dart';

/// User-interface preferences, deliberately independent of the store profile.
/// None of these values changes the accounting currency or any stored price.
enum AppThemePreference { system, light, dark }

enum AppLanguagePreference { system, es, en, pt }

enum AppNumberPreference { followLanguage, decimalComma, decimalPoint }

enum AppCurrencySymbolPreference { compact, distinctive }

final class AppPreferences {
  const AppPreferences({
    this.theme = AppThemePreference.system,
    this.language = AppLanguagePreference.system,
    this.numbers = AppNumberPreference.followLanguage,
    this.currencySymbol = AppCurrencySymbolPreference.compact,
    this.reduceEffects = false,
    this.posSoundEnabled = true,
    this.receipts = const ReceiptPreferences(),
  });

  final AppThemePreference theme;
  final AppLanguagePreference language;
  final AppNumberPreference numbers;
  final AppCurrencySymbolPreference currencySymbol;
  final bool reduceEffects;
  final bool posSoundEnabled;
  final ReceiptPreferences receipts;

  AppPreferences copyWith({
    AppThemePreference? theme,
    AppLanguagePreference? language,
    AppNumberPreference? numbers,
    AppCurrencySymbolPreference? currencySymbol,
    bool? reduceEffects,
    bool? posSoundEnabled,
    ReceiptPreferences? receipts,
  }) => AppPreferences(
    theme: theme ?? this.theme,
    language: language ?? this.language,
    numbers: numbers ?? this.numbers,
    currencySymbol: currencySymbol ?? this.currencySymbol,
    reduceEffects: reduceEffects ?? this.reduceEffects,
    posSoundEnabled: posSoundEnabled ?? this.posSoundEnabled,
    receipts: receipts ?? this.receipts,
  );

  Map<String, Object> toJson() => <String, Object>{
    'schemaVersion': 1,
    'theme': theme.name,
    'language': language.name,
    'numbers': numbers.name,
    'currencySymbol': currencySymbol.name,
    'reduceEffects': reduceEffects,
    'posSoundEnabled': posSoundEnabled,
    'receipts': receipts.toJson(),
  };

  factory AppPreferences.fromJson(Map<String, Object?> value) {
    if (value['schemaVersion'] != 1) {
      throw const FormatException('Unsupported app preferences version');
    }
    T pick<T extends Enum>(String field, List<T> options) {
      final raw = value[field];
      for (final option in options) {
        if (option.name == raw) return option;
      }
      throw FormatException('Invalid preference: $field');
    }

    final effects = value['reduceEffects'];
    if (effects is! bool) {
      throw const FormatException('Invalid reduced-effects preference');
    }
    // Older v1 preference files do not contain this optional setting.
    final sound = value.containsKey('posSoundEnabled')
        ? value['posSoundEnabled']
        : true;
    if (sound is! bool) {
      throw const FormatException('Invalid POS sound preference');
    }
    return AppPreferences(
      theme: pick('theme', AppThemePreference.values),
      language: pick('language', AppLanguagePreference.values),
      numbers: pick('numbers', AppNumberPreference.values),
      currencySymbol: pick(
        'currencySymbol',
        AppCurrencySymbolPreference.values,
      ),
      reduceEffects: effects,
      posSoundEnabled: sound,
      receipts: value.containsKey('receipts')
          ? ReceiptPreferences.fromJson(value['receipts'])
          : const ReceiptPreferences(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      theme == other.theme &&
      language == other.language &&
      numbers == other.numbers &&
      currencySymbol == other.currencySymbol &&
      reduceEffects == other.reduceEffects &&
      posSoundEnabled == other.posSoundEnabled &&
      receipts == other.receipts;

  @override
  int get hashCode => Object.hash(
    theme,
    language,
    numbers,
    currencySymbol,
    reduceEffects,
    posSoundEnabled,
    receipts,
  );
}
