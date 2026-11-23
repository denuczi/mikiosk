import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'legacy_storage_migration.dart';

Future<Directory>? _storageDirectory;

/// All local repositories share initialization before opening their files.
Future<Directory> resolveAppStorageDirectory() =>
    _storageDirectory ??= _resolveAppStorageDirectory();

Future<Directory> _resolveAppStorageDirectory() async {
  final directory = await getApplicationSupportDirectory();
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
