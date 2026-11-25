import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// The control database is deliberately separate from business data. A single
/// SQLite commit selects the next complete generation, never individual files.
final class StorageGenerations {
  StorageGenerations(this.root);

  final Directory root;
  static const databaseName = 'mikiosk.sqlite';
  static const preferencesName = 'mikiosk-preferences-v1.json';
  static const imagesName = 'product-images';
  static final _generationName = RegExp(r'^data-[A-Za-z0-9_-]+$');

  Directory get generations => Directory(p.join(root.path, 'generations'));
  Directory get recovery => Directory(p.join(root.path, 'recovery-backups'));

  Database _control() {
    root.createSync(recursive: true);
    final db = sqlite3.open(p.join(root.path, 'storage-control.sqlite'));
    try {
      db.execute('PRAGMA synchronous=FULL');
      db.execute(
        'CREATE TABLE IF NOT EXISTS active_storage (id INTEGER PRIMARY KEY CHECK(id=1), name TEXT NOT NULL, purge_recovery INTEGER NOT NULL, cleanup_pending INTEGER NOT NULL)',
      );
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  Directory? selected() {
    final db = _control();
    try {
      final rows = db.select('SELECT name FROM active_storage WHERE id=1');
      if (rows.isEmpty) return null;
      final name = rows.single['name'] as String;
      if (!_generationName.hasMatch(name)) {
        throw const FormatException('Invalid storage generation');
      }
      final path = p.join(generations.path, name);
      if (FileSystemEntity.typeSync(path, followLinks: false) !=
          FileSystemEntityType.directory) {
        throw StateError('Selected storage generation is missing');
      }
      if (FileSystemEntity.typeSync(
            p.join(path, databaseName),
            followLinks: false,
          ) !=
          FileSystemEntityType.file) {
        throw StateError('Selected database is missing');
      }
      return Directory(path);
    } finally {
      db.close();
    }
  }

  void _safeDirectory(Directory directory) {
    final kind = FileSystemEntity.typeSync(directory.path, followLinks: false);
    if (kind != FileSystemEntityType.notFound &&
        kind != FileSystemEntityType.directory) {
      throw StateError('Unexpected managed directory type');
    }
  }

  Directory stage() {
    _safeDirectory(generations);
    generations.createSync(recursive: true);
    return generations.createTempSync('data-');
  }

  /// Called only after validation, and while the old process is blocked.
  void activate(Directory directory, {required bool reset}) {
    final name = p.basename(directory.path);
    if (!_generationName.hasMatch(name) ||
        p.dirname(directory.absolute.path) != generations.absolute.path ||
        FileSystemEntity.typeSync(directory.path, followLinks: false) !=
            FileSystemEntityType.directory) {
      throw StateError('Invalid staged storage');
    }
    final db = _control();
    try {
      db.execute(
        'INSERT INTO active_storage VALUES (1, ?, ?, 1) ON CONFLICT(id) DO UPDATE SET name=excluded.name, purge_recovery=excluded.purge_recovery, cleanup_pending=1',
        [name, reset ? 1 : 0],
      );
    } finally {
      db.close();
    }
  }

  /// Only run on startup, under the process lock, before opening repositories.
  /// If cleanup fails, startup stops and retries on the next launch.
  Directory? prepareStartup() {
    _safeDirectory(generations);
    _safeDirectory(recovery);
    final active = selected();
    if (active != null) {
      final db = _control();
      try {
        final pending =
            db
                .select('SELECT cleanup_pending FROM active_storage WHERE id=1')
                .single['cleanup_pending'] ==
            1;
        if (pending) {
          final candidate = sqlite3.open(
            p.join(active.path, databaseName),
            mode: OpenMode.readOnly,
          );
          try {
            candidate.execute('PRAGMA trusted_schema=OFF');
            final result = candidate.select('PRAGMA quick_check');
            if (result.length != 1 || result.single.values.single != 'ok') {
              throw StateError(
                'Selected database failed startup integrity check',
              );
            }
          } finally {
            candidate.close();
          }
        }
      } finally {
        db.close();
      }
    }
    if (generations.existsSync()) {
      for (final entry in generations.listSync(followLinks: false)) {
        if (_generationName.hasMatch(p.basename(entry.path)) &&
            entry.path != active?.path) {
          entry.deleteSync(recursive: true);
        }
      }
    }
    for (final entry in root.listSync(followLinks: false)) {
      if (p.basename(entry.path).startsWith('.backup-work-') &&
          entry is Directory) {
        entry.deleteSync(recursive: true);
      }
    }
    if (active == null) return null;
    for (final entry in root.listSync(followLinks: false)) {
      final name = p.basename(entry.path);
      if (name == databaseName ||
          name == '$databaseName-wal' ||
          name == '$databaseName-shm' ||
          name == '$databaseName-journal' ||
          name == preferencesName ||
          name.startsWith('$preferencesName.') ||
          name == imagesName) {
        entry.deleteSync(recursive: true);
      }
    }
    final db = _control();
    try {
      final purge =
          db
              .select('SELECT purge_recovery FROM active_storage WHERE id=1')
              .single['purge_recovery'] ==
          1;
      if (purge) {
        if (recovery.existsSync()) recovery.deleteSync(recursive: true);
        // Old app data inside our own storage must not survive a reset.
        for (final suffix in ['', '-wal', '-shm', '-journal']) {
          final legacy = File(p.join(root.path, 'kiosk_pos.sqlite$suffix'));
          if (FileSystemEntity.typeSync(legacy.path, followLinks: false) !=
              FileSystemEntityType.notFound) {
            legacy.deleteSync();
          }
        }
      }
      db.execute(
        'UPDATE active_storage SET purge_recovery=0, cleanup_pending=0 WHERE id=1',
      );
    } finally {
      db.close();
    }
    return active;
  }
}
