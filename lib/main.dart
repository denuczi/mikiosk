import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/kiosk_app.dart';
import 'app/providers.dart';
import 'features/regional/data/bundled_country_pack_loader.dart';
import 'features/regional/domain/country_pack_catalog.dart';
import 'features/app_settings/data/file_app_preferences_repository.dart';
import 'core/domain/app_preferences.dart';
import 'features/app_settings/presentation/app_preferences_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Product thumbnails are decoded near their display size. Cap the shared
  // image cache so a large catalog cannot retain every image on low-memory
  // desktops.
  PaintingBinding.instance.imageCache
    ..maximumSize = 300
    ..maximumSizeBytes = 64 << 20;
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
        countryPackCatalogProvider.overrideWithValue(CountryPackCatalog(pack)),
        appPreferencesControllerProvider.overrideWithValue(
          preferencesController,
        ),
      ],
      child: const KioskApp(),
    ),
  );
}
