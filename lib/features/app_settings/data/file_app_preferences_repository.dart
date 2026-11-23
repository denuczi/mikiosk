import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../core/domain/app_preferences.dart';
import '../domain/app_preferences_repository.dart';

/// Local user preferences. This is NOT part of the store SQLite database.
/// Writes use a staging file and a short-lived recovery copy on Windows.
final class FileAppPreferencesRepository implements AppPreferencesRepository {
  const FileAppPreferencesRepository();

  Future<File> _file() async {
    final directory = await getApplicationSupportDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}mikiosk-preferences-v1.json',
    );
  }

  @override
  Future<AppPreferences> load() async {
    final file = await _file();
    if (!await file.exists()) return const AppPreferences();
    final json = jsonDecode(await file.readAsString());
    if (json is! Map<String, Object?>) {
      throw const FormatException('Invalid preferences document');
    }
    return AppPreferences.fromJson(json);
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final temporary = File('${file.path}.$stamp.tmp');
    final recovery = File('${file.path}.$stamp.recovery');
    var backedUp = false;
    try {
      await temporary.writeAsString(
        jsonEncode(preferences.toJson()),
        flush: true,
      );
      if (await file.exists()) {
        await file.copy(recovery.path);
        backedUp = true;
      }
      // File.rename replaces an existing destination on POSIX. On Windows,
      // replace the old file after a recovery copy has been created.
      try {
        await temporary.rename(file.path);
      } on FileSystemException {
        if (!Platform.isWindows || !backedUp) rethrow;
        await file.delete();
        await temporary.rename(file.path);
      }
    } catch (_) {
      if (backedUp && !await file.exists()) {
        await recovery.copy(file.path);
      }
      rethrow;
    } finally {
      if (await temporary.exists()) await temporary.delete();
      if (await recovery.exists()) await recovery.delete();
    }
  }
}
