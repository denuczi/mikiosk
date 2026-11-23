import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Imports a consistent snapshot and retains the originals for recovery.
/// Run with the old application closed; existing destination data wins.
Future<void> migrateLegacyStorage(
  Directory directory, {
  required List<Directory> legacyDirectories,
}) async {
  await directory.create(recursive: true);
  final destination = File('${directory.path}/mikiosk.sqlite');
  if (await destination.exists()) return;

  final sources = <File>[];
  for (final legacy in legacyDirectories) {
    final source = File('${legacy.path}/kiosk_pos.sqlite');
    if (await source.exists()) sources.add(source);
  }
  // Multiple stores need an explicit choice, never an arbitrary first match.
  if (sources.length > 1) {
    throw StateError(
      'Multiple legacy stores found; select one before migration.',
    );
  }
  final source = sources.singleOrNull;
  final preferenceSources = source == null
      ? legacyDirectories
      : [source.parent];
  final preferences = File('${directory.path}/mikiosk-preferences-v1.json');
  if (!await preferences.exists()) {
    for (final legacy in preferenceSources) {
      final original = File('${legacy.path}/mikiosk-preferences-v1.json');
      if (original.path != preferences.path && await original.exists()) {
        final staging = await directory.createTemp('.mikiosk-preferences-');
        try {
          final snapshot = await original.copy(
            '${staging.path}/preferences.json',
          );
          if (!await preferences.exists()) {
            await snapshot.rename(preferences.path);
          }
        } finally {
          await staging.delete(recursive: true);
        }
        break;
      }
    }
  }
  if (source == null) return;

  final staging = await directory.createTemp('.mikiosk-migration-');
  try {
    final snapshot = File('${staging.path}/mikiosk.sqlite');
    final original = sqlite3.open(source.path, mode: OpenMode.readOnly);
    try {
      final backup = sqlite3.open(snapshot.path);
      try {
        await original.backup(backup).drain<void>();
        final result = backup.select('PRAGMA quick_check');
        if (result.length != 1 || result.single.values.single != 'ok') {
          throw StateError(
            'Legacy database backup failed its integrity check.',
          );
        }
      } finally {
        backup.close();
      }
    } finally {
      original.close();
    }
    if (!await destination.exists()) {
      await snapshot.rename(destination.path);
    }
  } finally {
    await staging.delete(recursive: true);
  }
}
