import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/app_settings/domain/app_preferences_repository.dart';
import 'package:mikiosk/core/domain/app_preferences.dart';
import 'package:mikiosk/features/app_settings/presentation/app_preferences_controller.dart';

final class _InMemoryRepository implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failWrites = false;
  int writes = 0;

  @override
  Future<AppPreferences> load() async => value;

  @override
  Future<void> save(AppPreferences preferences) async {
    if (failWrites) throw StateError('Simulated disk failure');
    writes++;
    value = preferences;
  }
}

void main() {
  test(
    'preferences round-trip strictly and keep the store currency untouched',
    () {
      const settings = AppPreferences(
        theme: AppThemePreference.dark,
        language: AppLanguagePreference.es,
        numbers: AppNumberPreference.decimalComma,
        currencySymbol: AppCurrencySymbolPreference.distinctive,
        reduceEffects: true,
        posSoundEnabled: false,
      );
      expect(AppPreferences.fromJson(settings.toJson()), settings);
      expect(settings.toJson().containsKey('storeId'), isFalse);
      expect(settings.toJson().containsKey('currencyCode'), isFalse);
      final changed = settings.copyWith(language: AppLanguagePreference.pt);
      expect(changed.language, AppLanguagePreference.pt);
      expect(settings.language, AppLanguagePreference.es);
    },
  );

  test('unknown schema and values fail instead of silently discarding user choices', () {
    final existing = const AppPreferences().toJson();
    expect(
      () => AppPreferences.fromJson({...existing, 'schemaVersion': 2}),
      throwsFormatException,
    );
    expect(
      () => AppPreferences.fromJson({...existing, 'language': 'xx'}),
      throwsFormatException,
    );
    expect(
      () => AppPreferences.fromJson({...existing, 'reduceEffects': 'yes'}),
      throwsFormatException,
    );
  });

  test(
    'legacy preferences default to sound and reject invalid sound values',
    () {
      final legacy = const AppPreferences().toJson()..remove('posSoundEnabled');
      expect(AppPreferences.fromJson(legacy).posSoundEnabled, isTrue);
      expect(
        () => AppPreferences.fromJson({...legacy, 'posSoundEnabled': 'yes'}),
        throwsFormatException,
      );
      expect(
        () => AppPreferences.fromJson({...legacy, 'posSoundEnabled': null}),
        throwsFormatException,
      );
      final muted = const AppPreferences().copyWith(posSoundEnabled: false);
      expect(muted, isNot(const AppPreferences()));
      expect(AppPreferences.fromJson(muted.toJson()), muted);
    },
  );

  test('failed persistence leaves the visible preferences unchanged', () async {
    final storage = _InMemoryRepository()..failWrites = true;
    final controller = AppPreferencesController(repository: storage);
    addTearDown(controller.dispose);
    await expectLater(
      controller.update((p) => p.copyWith(theme: AppThemePreference.dark)),
      throwsStateError,
    );
    expect(controller.value.theme, AppThemePreference.system);
    storage.failWrites = false;
    await controller.update((p) => p.copyWith(theme: AppThemePreference.dark));
    expect(controller.value.theme, AppThemePreference.dark);
    expect(storage.writes, 1);
  });

  test('corrupted preferences remain protected until explicit reset', () async {
    final storage = _InMemoryRepository();
    final controller = AppPreferencesController(
      repository: storage,
      readFailure: true,
    );
    addTearDown(controller.dispose);
    await expectLater(
      controller.update((p) => p.copyWith(language: AppLanguagePreference.pt)),
      throwsStateError,
    );
    expect(storage.writes, 0);
    await controller.resetCorruptPreferences();
    expect(storage.writes, 1);
    expect(controller.readFailure, isFalse);
  });
}
