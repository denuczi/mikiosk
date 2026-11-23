import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/kiosk_app.dart';
import 'app/providers.dart';
import 'features/regional/data/bundled_country_pack_loader.dart';
import 'features/app_settings/data/file_app_preferences_repository.dart';
import 'core/domain/app_preferences.dart';
import 'features/app_settings/presentation/app_preferences_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final pack = await const BundledCountryPackLoader().loadGeneric();
  final preferencesStore = const FileAppPreferencesRepository();
  AppPreferences initialPreferences;
  var readFailure = false;
  try {
    initialPreferences = await preferencesStore.load();
  } catch (_) {
    // Keep the app available, but prevent overwriting an unreadable file.
    // The Settings screen explicitly offers to reset its preferences.
    initialPreferences = const AppPreferences();
    readFailure = true;
  }
  final preferencesController = AppPreferencesController(
    initial: initialPreferences,
    repository: preferencesStore,
    readFailure: readFailure,
  );
  runApp(
    ProviderScope(
      overrides: [
        countryPackProvider.overrideWithValue(pack),
        appPreferencesControllerProvider.overrideWithValue(
          preferencesController,
        ),
      ],
      child: const KioskApp(),
    ),
  );
}
