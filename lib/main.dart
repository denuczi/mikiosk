import 'package:material_ui/material_ui.dart';

import 'app/access_application.dart';
import 'core/data/app_database.dart';
import 'core/data/system_clock.dart';
import 'features/access/data/access_installation.dart';
import 'features/access/data/local_access_service.dart';
import 'core/data/app_storage.dart';
import 'features/regional/data/bundled_country_pack_loader.dart';
import 'features/regional/domain/country_pack_catalog.dart';
import 'features/app_settings/data/file_app_preferences_repository.dart';
import 'core/domain/app_preferences.dart';
import 'features/app_settings/presentation/app_preferences_controller.dart';

Future<void> main() async {
  final startedAt = DateTime.now().millisecondsSinceEpoch;
  WidgetsFlutterBinding.ensureInitialized();
  // Product thumbnails are decoded near their display size. Cap the shared
  // image cache so a large catalog cannot retain every image on low-memory
  // desktops.
  PaintingBinding.instance.imageCache
    ..maximumSize = 300
    ..maximumSizeBytes = 64 << 20;
  try {
    await initializeStorage();
  } catch (_) {
    final language =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final message = switch (language) {
      'es' => 'No se pudo abrir el almacenamiento. Cierra otras instancias de Mikiosk y vuelve a iniciar. Si el problema continúa, conserva los archivos de datos.',
      'pt' => 'Não foi possível abrir o armazenamento. Feche outras instâncias do Mikiosk e reinicie. Se o problema continuar, preserve os arquivos de dados.',
      _ => 'Storage could not be opened. Close other Mikiosk instances and restart. If the problem persists, preserve your data files.',
    };
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message),
            ),
          ),
        ),
      ),
    );
    return;
  }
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
  LocalAccessService? accessService;
  try {
    accessService = openAccessInstallation(
      await resolveStorageRoot(),
      const SystemClock(),
    );
  } catch (_) {
    // A missing or corrupt security state never enables unrestricted access.
  }
  runApp(
    AccessApplication(
      service: accessService,
      database: AppDatabase.open(),
      preferences: preferencesController,
      catalog: CountryPackCatalog(pack),
      startedAt: startedAt,
    ),
  );
}
