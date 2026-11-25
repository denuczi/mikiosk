import 'dart:convert';
import 'dart:io';

import '../../../core/data/app_storage.dart';
import '../../../core/domain/app_preferences.dart';
import '../domain/app_preferences_repository.dart';

/// Local preferences, with a durable recovery file for interrupted replacement.
final class FileAppPreferencesRepository implements AppPreferencesRepository {
  const FileAppPreferencesRepository({this.directory});

  final Directory? directory;
  static const maxBytes = 1024 * 1024;

  Future<File> _file() async {
    final base = directory ?? await resolveAppStorageDirectory();
    return File(
      '${base.path}${Platform.pathSeparator}mikiosk-preferences-v1.json',
    );
  }

  Future<AppPreferences> _read(File file) async {
    final handle = await file.open();
    try {
      final length = await handle.length();
      if (length > maxBytes) {
        throw const FormatException('Preferences exceed size limit');
      }
      final bytes = await handle.read(length + 1);
      if (bytes.length != length) {
        throw const FormatException('Preferences changed during read');
      }
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map<String, Object?>) {
        throw const FormatException('Invalid preferences document');
      }
      return AppPreferences.fromJson(json);
    } finally {
      await handle.close();
    }
  }

  @override
  Future<AppPreferences> load() async {
    final file = await _file();
    if (await file.exists()) return _read(file);
    final recovery = File('${file.path}.recovery');
    if (!await recovery.exists()) return const AppPreferences();
    final restored = await _read(recovery);
    // Restore only a missing primary. An invalid existing primary must remain
    // visible as an error until the user explicitly chooses to reset it.
    await recovery.rename(file.path);
    return restored;
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    final recovery = File('${file.path}.recovery');
    try {
      await temporary.writeAsString(
        jsonEncode(preferences.toJson()),
        flush: true,
      );
      if (Platform.isWindows && await file.exists()) {
        // Keep the previous primary during Windows replacement without copying
        // a potentially oversized corrupt document.
        // If interrupted, load() recovers it before opening the workspace.
        // POSIX can replace the primary directly with an atomic rename.
        await file.rename(recovery.path);
      }
      await temporary.rename(file.path);
    } catch (_) {
      if (!await file.exists() && await recovery.exists()) {
        await recovery.rename(file.path);
      }
      rethrow;
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
    // The new primary is committed. Cleanup is best effort and must not report
    // a failed save after the new settings have already reached disk.
    try {
      if (await recovery.exists()) await recovery.delete();
    } on FileSystemException {
      // A later successful save can replace this stale recovery file.
    }
  }
}
