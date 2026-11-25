import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'legacy_storage_migration.dart';
import 'storage_generations.dart';

Future<Directory>? _storageDirectory;
RandomAccessFile? _instanceLock;

bool get storageMaintenanceAvailable => _instanceLock != null;

Future<Directory> resolveStorageRoot() => getApplicationSupportDirectory();

/// Hold the OS lock until process exit, including during restore/reset staging.
Future<void> initializeStorage() async {
  final root = await resolveStorageRoot();
  await root.create(recursive: true);
  final lock = await File('${root.path}/instance.lock')
      .open(mode: FileMode.append);
  try {
    await lock.lock(FileLock.exclusive);
    _instanceLock = lock;
    await resolveAppStorageDirectory();
  } catch (_) {
    _instanceLock = null;
    await lock.close();
    rethrow;
  }
}

/// All local repositories share initialization before opening their files.
Future<Directory> resolveAppStorageDirectory() =>
    _storageDirectory ??= _resolveAppStorageDirectory();

Future<Directory> _resolveAppStorageDirectory() async {
  final directory = await resolveStorageRoot();
  final generation = StorageGenerations(directory).prepareStartup();
  if (generation != null) return generation;
  await migrateLegacyStorage(
    directory,
    legacyDirectories: [
      directory,
      if (Platform.isLinux) ...[
        Directory('${directory.parent.path}/org.kioskpos.kiosk_pos'),
        Directory('${directory.parent.path}/kiosk_pos'),
      ],
    ],
  );
  return directory;
}
