import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../domain/app_preferences.dart';
import 'storage_generations.dart';
import 'purchase_schema.dart';
import 'commercial_audit_schema.dart';
import 'report_performance_schema.dart';

enum BackupIssue {
  invalid,
  incompatible,
  pending,
  missingFile,
  limit,
  destination,
}

final class BackupException implements Exception {
  const BackupException(this.issue);
  final BackupIssue issue;
}

/// Versioned, single-file backup: fixed magic, uint32 manifest length, JSON
/// manifest, then byte streams in manifest order. No archive paths are trusted.
final class BackupService {
  const BackupService({
    required this.root,
    required this.active,
    required this.schemaVersion,
  });

  final Directory root;
  final Directory active;
  final int schemaVersion;
  static const extension = 'mikiosk-backup';
  static const _magic = 'MIKIOSK-BACKUP-1\n';
  static const _maxManifest = 16 * 1024 * 1024;
  static const _maxBytes = 16 * 1024 * 1024 * 1024;
  static const _chunk = 256 * 1024;
  static const _maxPreferences = 1024 * 1024;
  static const _maxImage = 5 * 1024 * 1024;
  static final _imagePath = RegExp(
    r'^product-images/[A-Za-z0-9_-]+\.(jpg|jpeg|png|webp)$',
  );

  static bool _validPath(String name) =>
      name == StorageGenerations.databaseName ||
      name == StorageGenerations.preferencesName ||
      _imagePath.hasMatch(name);

  static File _file(Directory base, String name) {
    if (!_validPath(name)) throw const BackupException(BackupIssue.invalid);
    return File(p.joinAll([base.path, ...name.split('/')]));
  }

  static void _regular(File file) {
    if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const BackupException(BackupIssue.missingFile);
    }
  }

  static int _limit(String name) => name == StorageGenerations.preferencesName
      ? _maxPreferences
      : _imagePath.hasMatch(name)
      ? _maxImage
      : _maxBytes;

  static void _validatePreferences(Directory directory) {
    final file = _file(directory, StorageGenerations.preferencesName);
    if (!file.existsSync()) return;
    _regular(file);
    if (file.lengthSync() > _maxPreferences) {
      throw const BackupException(BackupIssue.limit);
    }
    final raw = jsonDecode(file.readAsStringSync());
    if (raw is! Map<String, Object?>) {
      throw const BackupException(BackupIssue.invalid);
    }
    AppPreferences.fromJson(raw);
  }

  Database _open(Directory directory) {
    final file = _file(directory, StorageGenerations.databaseName);
    _regular(file);
    final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      db.execute('PRAGMA trusted_schema=OFF');
      db.execute('PRAGMA busy_timeout=5000');
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  Set<String> _images(Database db) {
    // Every manifest entry needs at least 100 bytes (path, size, SHA-256 and
    // field names). Reject impossible manifests before materializing all paths.
    const maxEntries = _maxManifest ~/ 100;
    if (db
        .select(
          'SELECT 1 FROM catalog_products WHERE image_path IS NOT NULL AND length(image_path)>512 LIMIT 1',
        )
        .isNotEmpty) {
      throw const BackupException(BackupIssue.invalid);
    }
    final rows = db.select(
      'SELECT DISTINCT image_path FROM catalog_products WHERE image_path IS NOT NULL LIMIT ?',
      [maxEntries + 1],
    );
    if (rows.length > maxEntries) {
      throw const BackupException(BackupIssue.limit);
    }
    return rows.map((row) => row['image_path'] as String).toSet();
  }

  void _validate(Database db, {int? expectedVersion}) {
    if (db.select('PRAGMA user_version').single.values.single !=
        (expectedVersion ?? schemaVersion)) {
      throw const BackupException(BackupIssue.incompatible);
    }
    final result = db.select('PRAGMA integrity_check');
    if (result.length != 1 ||
        result.single.values.single != 'ok' ||
        db
            .select('SELECT 1 FROM pragma_foreign_key_check LIMIT 1')
            .isNotEmpty) {
      throw const BackupException(BackupIssue.invalid);
    }
  }

  // Compare table columns and other schema definitions. Table CREATE SQL may
  // differ after historical migrations; incompatible object definitions fail closed.
  Set<String> _schema(Database db) {
    final objects = db.select(
      "SELECT type, name, sql FROM sqlite_schema WHERE name NOT GLOB 'sqlite_*'",
    );
    final signature = <String>{};
    for (final row in objects) {
      final type = row['type'] as String;
      final name = row['name'] as String;
      final sql = row['sql'] as String?;
      if (type == 'table') {
        final escaped = name.replaceAll('"', '""');
        // Column order may differ between fresh installs and migrated stores.
        final columns =
            db
                .select('PRAGMA table_xinfo("$escaped")')
                .map(
                  (column) => jsonEncode([
                    column['name'],
                    column['type'],
                    column['notnull'],
                    column['dflt_value'],
                    column['pk'],
                    column['hidden'],
                  ]),
                )
                .toList()
              ..sort();
        final foreignKeys =
            db
                .select('PRAGMA foreign_key_list("$escaped")')
                .map(
                  (key) => jsonEncode([
                    key['table'],
                    key['from'],
                    key['to'],
                    key['on_update'],
                    key['on_delete'],
                    key['match'],
                  ]),
                )
                .toList()
              ..sort();
        signature.add(
          '$type:$name:${jsonEncode(columns)}:${jsonEncode(foreignKeys)}',
        );
      } else {
        signature.add(
          '$type:$name:${sql?.replaceAll(RegExp(r'\s+'), ' ').trim()}',
        );
      }
    }
    return signature;
  }

  // A separate connection reserves SQLite's writer slot. Other connections
  // can read the committed snapshot, but cannot change it during packaging.
  Database _freeze() {
    final file = _file(active, StorageGenerations.databaseName);
    _regular(file);
    final db = sqlite3.open(file.path);
    try {
      db.execute('PRAGMA busy_timeout=5000');
      db.execute('BEGIN IMMEDIATE');
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  void _release(Database db) {
    // No writes are made on the reservation connection. Closing rolls back
    // its empty transaction and releases the writer slot.
    db.close();
  }

  void _assertNoPending(Database db) {
    if (db
        .select(
          "SELECT 1 FROM checkout_attempt_records WHERE state='open' UNION ALL SELECT 1 FROM sale_return_attempts WHERE state='open' LIMIT 1",
        )
        .isNotEmpty) {
      throw const BackupException(BackupIssue.pending);
    }
  }

  Future<void> _snapshot(Directory directory) async {
    final original = _open(active);
    try {
      final pages =
          original.select('PRAGMA page_count').single.values.single as int;
      final pageSize =
          original.select('PRAGMA page_size').single.values.single as int;
      if (pages > _maxBytes ~/ pageSize) {
        throw const BackupException(BackupIssue.limit);
      }
      final copy = sqlite3.open(
        _file(directory, StorageGenerations.databaseName).path,
      );
      try {
        await original.backup(copy).drain<void>();
        copy.execute('PRAGMA journal_mode=DELETE');
        _validate(copy);
      } finally {
        copy.close();
      }
    } finally {
      original.close();
    }
    var total = _file(directory, StorageGenerations.databaseName).lengthSync();
    final db = _open(directory);
    try {
      for (final name in _images(db)) {
        final image = _file(active, name);
        _regular(image);
        if (FileSystemEntity.typeSync(image.parent.path, followLinks: false) !=
            FileSystemEntityType.directory) {
          throw const BackupException(BackupIssue.invalid);
        }
        final size = image.lengthSync();
        if (size > _maxImage || size > _maxBytes - total) {
          throw const BackupException(BackupIssue.limit);
        }
        total += size;
        final target = _file(directory, name);
        target.parent.createSync(recursive: true);
        image.copySync(target.path);
      }
    } finally {
      db.close();
    }
    final preferences = _file(active, StorageGenerations.preferencesName);
    if (preferences.existsSync()) {
      _regular(preferences);
      final size = preferences.lengthSync();
      if (size > _maxPreferences || size > _maxBytes - total) {
        throw const BackupException(BackupIssue.limit);
      }
      preferences.copySync(
        _file(directory, StorageGenerations.preferencesName).path,
      );
    }
    _validatePreferences(directory);
  }

  /// Never allow the user to overwrite managed app data or another backup.
  void _checkDestination(File destination, {required bool internal}) {
    final parent = destination.parent.resolveSymbolicLinksSync();
    final base = root.resolveSymbolicLinksSync();
    if (!internal && (p.equals(parent, base) || p.isWithin(base, parent))) {
      throw const BackupException(BackupIssue.destination);
    }
    if (FileSystemEntity.typeSync(destination.path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const BackupException(BackupIssue.destination);
    }
  }

  Future<void> create(File destination) async {
    final lock = _freeze();
    try {
      await _create(destination, internal: false);
    } finally {
      _release(lock);
    }
  }

  Future<void> _create(File destination, {required bool internal}) async {
    _checkDestination(destination, internal: internal);
    final work = root.createTempSync('.backup-work-');
    Directory? output;
    try {
      await _snapshot(work);
      final names = <String>[StorageGenerations.databaseName];
      if (_file(work, StorageGenerations.preferencesName).existsSync()) {
        names.add(StorageGenerations.preferencesName);
      }
      final db = _open(work);
      try {
        names.addAll(_images(db).toList()..sort());
      } finally {
        db.close();
      }
      final entries = <Map<String, Object>>[];
      var total = 0;
      for (final name in names) {
        final file = _file(work, name);
        final length = file.lengthSync();
        total += length;
        if (length > _limit(name) || total > _maxBytes) {
          throw const BackupException(BackupIssue.limit);
        }
        entries.add({
          'name': name,
          'size': length,
          'sha256': (await sha256.bind(file.openRead()).first).toString(),
        });
      }
      final manifest = utf8.encode(
        jsonEncode({
          'format': 1,
          'app': 'io.github.denuczi.mikiosk',
          'schema': schemaVersion,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'files': entries,
        }),
      );
      if (manifest.length > _maxManifest) {
        throw const BackupException(BackupIssue.limit);
      }
      output = destination.parent.createTempSync('.mikiosk-export-');
      final temporary = File(p.join(output.path, 'backup'));
      final writer = temporary.openSync(mode: FileMode.write);
      try {
        writer.writeFromSync(ascii.encode(_magic));
        writer.writeFromSync(
          (ByteData(4)..setUint32(0, manifest.length)).buffer.asUint8List(),
        );
        writer.writeFromSync(manifest);
        for (final name in names) {
          final reader = _file(work, name).openSync();
          try {
            while (true) {
              final bytes = reader.readSync(_chunk);
              if (bytes.isEmpty) break;
              writer.writeFromSync(bytes);
            }
          } finally {
            reader.closeSync();
          }
        }
        writer.flushSync();
      } finally {
        writer.closeSync();
      }
      // Read back and validate before making the file visible to the user.
      final check = root.createTempSync('.backup-work-');
      try {
        await _extract(temporary, check);
      } finally {
        check.deleteSync(recursive: true);
      }
      _checkDestination(destination, internal: internal);
      temporary.renameSync(destination.path);
    } finally {
      // A cleanup error must not report failure after publication. Startup
      // retries abandoned work in managed storage.
      for (final directory in [?output, work]) {
        try {
          directory.deleteSync(recursive: true);
        } on FileSystemException {
          // The published backup remains valid.
        }
      }
    }
  }

  Uint8List _read(RandomAccessFile file, int count) {
    final result = file.readSync(count);
    if (result.length != count) {
      throw const BackupException(BackupIssue.invalid);
    }
    return result;
  }

  Future<void> _extract(File source, Directory directory) async {
    try {
      await _extractChecked(source, directory);
    } on FormatException {
      throw const BackupException(BackupIssue.invalid);
    } on SqliteException {
      throw const BackupException(BackupIssue.invalid);
    }
  }

  Future<void> _extractChecked(File source, Directory directory) async {
    _regular(source);
    final reader = source.openSync();
    final names = <String>{};
    var legacyV23 = false;
    var legacyAudit = false;
    var legacyAuditGuard = false;
    var legacyReportIndexes = false;
    try {
      if (ascii.decode(_read(reader, _magic.length)) != _magic) {
        throw const BackupException(BackupIssue.invalid);
      }
      final length = ByteData.sublistView(_read(reader, 4)).getUint32(0);
      if (length == 0 || length > _maxManifest) {
        throw const BackupException(BackupIssue.limit);
      }
      final raw = jsonDecode(utf8.decode(_read(reader, length)));
      if (raw is! Map<String, Object?> ||
          raw['format'] != 1 ||
          raw['app'] != 'io.github.denuczi.mikiosk') {
        throw const BackupException(BackupIssue.invalid);
      }
      legacyV23 =
          (schemaVersion >= 24 && schemaVersion <= 27) && raw['schema'] == 23;
      legacyAudit =
          (schemaVersion >= 25 && schemaVersion <= 27) &&
          (raw['schema'] == 24 || legacyV23);
      legacyAuditGuard =
          (schemaVersion == 26 || schemaVersion == 27) && raw['schema'] == 25;
      legacyReportIndexes =
          schemaVersion == 27 &&
          (legacyV23 || legacyAudit || legacyAuditGuard || raw['schema'] == 26);
      if (raw['schema'] != schemaVersion &&
          !legacyV23 &&
          !legacyAudit &&
          !legacyAuditGuard &&
          !legacyReportIndexes) {
        throw const BackupException(BackupIssue.incompatible);
      }
      final entries = raw['files'];
      if (entries is! List<Object?> || entries.isEmpty) {
        throw const BackupException(BackupIssue.invalid);
      }
      var total = 0;
      for (final entry in entries) {
        if (entry is! Map<String, Object?>) {
          throw const BackupException(BackupIssue.invalid);
        }
        final name = entry['name'];
        final size = entry['size'];
        final hash = entry['sha256'];
        if (name is! String ||
            !_validPath(name) ||
            !names.add(name) ||
            size is! int ||
            size < 0 ||
            hash is! String ||
            !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
          throw const BackupException(BackupIssue.invalid);
        }
        total += size;
        if (size > _limit(name) ||
            total > _maxBytes ||
            size > reader.lengthSync() - reader.positionSync()) {
          throw const BackupException(BackupIssue.limit);
        }
        final target = _file(directory, name);
        target.parent.createSync(recursive: true);
        final writer = target.openSync(mode: FileMode.write);
        try {
          var remaining = size;
          while (remaining > 0) {
            final bytes = _read(
              reader,
              remaining > _chunk ? _chunk : remaining,
            );
            writer.writeFromSync(bytes);
            remaining -= bytes.length;
          }
          writer.flushSync();
        } finally {
          writer.closeSync();
        }
        if ((await sha256.bind(target.openRead()).first).toString() != hash) {
          throw const BackupException(BackupIssue.invalid);
        }
      }
      if (reader.positionSync() != reader.lengthSync() ||
          !names.contains(StorageGenerations.databaseName)) {
        throw const BackupException(BackupIssue.invalid);
      }
    } finally {
      reader.closeSync();
    }
    _validatePreferences(directory);
    final restored = _open(directory);
    try {
      _validate(
        restored,
        expectedVersion: legacyV23
            ? 23
            : legacyAudit
            ? 24
            : legacyAuditGuard
            ? 25
            : legacyReportIndexes
            ? 26
            : schemaVersion,
      );
      final current = _open(active);
      try {
        final expected = _schema(current);
        if (legacyV23) {
          expected.removeWhere(
            (entry) => entry.split(':')[1].startsWith('procurement_'),
          );
        }
        if (legacyAudit) {
          expected.removeWhere(
            (entry) => entry.split(':')[1].startsWith('commercial_audit_'),
          );
        }
        if (legacyAuditGuard) {
          expected.removeWhere(
            (entry) => entry.startsWith('trigger:commercial_audit_no_replace:'),
          );
        }
        if (legacyReportIndexes) {
          expected.removeWhere(
            (entry) =>
                reportPerformanceIndexes.containsKey(entry.split(':')[1]),
          );
        }
        final actual = _schema(restored);
        if (expected.length != actual.length || !expected.containsAll(actual)) {
          throw const BackupException(BackupIssue.incompatible);
        }
      } finally {
        current.close();
      }
      final images = _images(restored);
      if (images.length != names.where(_imagePath.hasMatch).length ||
          !names.containsAll(images)) {
        throw const BackupException(BackupIssue.invalid);
      }
    } finally {
      restored.close();
    }
    // The staged file has passed hash, integrity, FK, image and schema checks.
    // Upgrade only the staged copy, never the current database or source backup.
    if (legacyV23 || legacyAudit || legacyAuditGuard || legacyReportIndexes) {
      final staged = sqlite3.open(
        _file(directory, StorageGenerations.databaseName).path,
      );
      try {
        staged.execute('PRAGMA trusted_schema=OFF');
        staged.execute('PRAGMA foreign_keys=ON');
        staged.execute('BEGIN IMMEDIATE');
        try {
          if (legacyV23) {
            for (final statement in purchaseSchemaStatements) {
              staged.execute(statement);
            }
          }
          if (legacyAudit) {
            for (final statement in commercialAuditSchemaStatements) {
              if (schemaVersion == 25 &&
                  statement == commercialAuditNoReplaceStatement) {
                continue;
              }
              staged.execute(statement);
            }
          }
          if (legacyAuditGuard) {
            staged.execute(commercialAuditNoReplaceStatement);
          }
          if (legacyReportIndexes) {
            for (final statement in reportPerformanceStatements) {
              staged.execute(statement);
            }
          }
          staged.execute('PRAGMA user_version=$schemaVersion');
          _validate(staged);
          staged.execute('COMMIT');
        } catch (_) {
          staged.execute('ROLLBACK');
          rethrow;
        }
      } finally {
        staged.close();
      }
    }
  }

  /// Validate first, create a verified preventive copy, and select the new
  /// generation as the last operation. The caller must close the process.
  Future<String> restore(File source) async {
    final lock = _freeze();
    try {
      _assertNoPending(lock);
      return await _restoreFrozen(source);
    } finally {
      _release(lock);
    }
  }

  Future<String> _restoreFrozen(File source) async {
    final storage = StorageGenerations(root);
    final stage = storage.stage();
    var committed = false;
    try {
      await _extract(source, stage);
      storage.recovery.createSync(recursive: true);
      final recovery = File(
        p.join(
          storage.recovery.path,
          'before-restore-${DateTime.now().microsecondsSinceEpoch}.$extension',
        ),
      );
      await _create(recovery, internal: true);
      storage.activate(stage, reset: false);
      committed = true;
      return recovery.path;
    } finally {
      if (!committed) stage.deleteSync(recursive: true);
    }
  }

  void reset() {
    final lock = _freeze();
    try {
      _assertNoPending(lock);
      _resetFrozen();
    } finally {
      _release(lock);
    }
  }

  void _resetFrozen() {
    final storage = StorageGenerations(root);
    final stage = storage.stage();
    var committed = false;
    try {
      final empty = sqlite3.open(
        _file(stage, StorageGenerations.databaseName).path,
      );
      try {
        empty.execute('PRAGMA user_version=0');
      } finally {
        empty.close();
      }
      storage.activate(stage, reset: true);
      committed = true;
    } finally {
      if (!committed) stage.deleteSync(recursive: true);
    }
  }
}
