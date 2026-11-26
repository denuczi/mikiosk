import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import '../../../core/domain/clock.dart';
import '../domain/access_policy.dart';
import 'access_credentials.dart';

/// Independent of business generations. Only open under the application's
/// existing process lock. The installation host owns this connection.
final class LocalAccessService {
  LocalAccessService._(this._db, this._clock, this._path);

  static final _openPaths = <String>{};

  static const idleChoices = [1, 5, 10, 15, 30];
  static const fileName = 'access-control.sqlite';
  static const _ownerRole = 'owner';
  static const _recoveryScope = 'recovery';
  static const _maxOperators = 100;
  final Database _db;
  final Clock _clock;
  final String _path;
  bool _busy = false;
  bool _closed = false;

  /// Explicit creation only; an existing or damaged store is never replaced.
  static LocalAccessService create(Directory root, Clock clock) {
    final file = File(p.join(root.resolveSymbolicLinksSync(), fileName));
    if (_openPaths.contains(file.path)) {
      throw const AccessException(AccessIssue.busy);
    }
    file.createSync(exclusive: true);
    final db = sqlite3.open(file.path, mode: OpenMode.readWrite);
    final service = LocalAccessService._(db, clock, file.path);
    try {
      service._configure();
      service._transaction(() {
        db.execute('''
          CREATE TABLE access_meta (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            recovery_digest TEXT,
            epoch INTEGER NOT NULL CHECK (epoch >= 0),
            enabled INTEGER NOT NULL CHECK (enabled IN (0, 1)),
            installation_id TEXT NOT NULL,
            idle_minutes INTEGER NOT NULL CHECK (idle_minutes IN (1, 5, 10, 15, 30))
          );
        ''');
        db.execute('INSERT INTO access_meta VALUES (1, NULL, 0, 0, ?, 5)', [
          const Uuid().v7(),
        ]);
        db.execute('''
          CREATE TABLE operators (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            role TEXT NOT NULL CHECK (role IN ('owner', 'cashier')),
            active INTEGER NOT NULL CHECK (active IN (0, 1)),
            salt TEXT NOT NULL,
            digest TEXT NOT NULL,
            version INTEGER NOT NULL
          );
        ''');
        db.execute('''
          CREATE UNIQUE INDEX one_owner ON operators(role)
          WHERE role = 'owner';
        ''');
        db.execute('''
          CREATE TABLE access_attempts (
            scope TEXT PRIMARY KEY NOT NULL,
            failures INTEGER NOT NULL CHECK (failures BETWEEN 0 AND 20),
            last_seen INTEGER NOT NULL,
            blocked_until INTEGER NOT NULL
          );
        ''');
        db.execute('''
          CREATE TABLE access_events (
            id INTEGER PRIMARY KEY,
            kind TEXT NOT NULL,
            operator_id TEXT NOT NULL,
            occurred_at INTEGER NOT NULL
          );
        ''');
        db.execute('PRAGMA user_version = 2');
      });
      _openPaths.add(file.path);
      return service;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  /// Opening never creates an empty store when the expected file is absent.
  static LocalAccessService open(Directory root, Clock clock) {
    final path = p.join(root.resolveSymbolicLinksSync(), fileName);
    if (_openPaths.contains(path)) {
      throw const AccessException(AccessIssue.busy);
    }
    if (FileSystemEntity.typeSync(path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const AccessException(AccessIssue.unavailable);
    }
    final db = sqlite3.open(path, mode: OpenMode.readWrite);
    final service = LocalAccessService._(db, clock, path);
    try {
      service._configure();
      final version = db.select('PRAGMA user_version').single.values.single;
      if ((version != 1 && version != 2) ||
          db.select('PRAGMA quick_check(1)').single.values.single != 'ok') {
        throw const AccessException(AccessIssue.unavailable);
      }
      if (version == 1) {
        service._validateState(legacy: true);
        service._transaction(() {
          db.execute(
            'ALTER TABLE access_meta ADD COLUMN enabled INTEGER NOT NULL DEFAULT 0 CHECK (enabled IN (0, 1))',
          );
          db.execute(
            "ALTER TABLE access_meta ADD COLUMN installation_id TEXT NOT NULL DEFAULT ''",
          );
          db.execute(
            'ALTER TABLE access_meta ADD COLUMN idle_minutes INTEGER NOT NULL DEFAULT 5 CHECK (idle_minutes IN (1, 5, 10, 15, 30))',
          );
          db.execute(
            'UPDATE access_meta SET enabled=CASE WHEN recovery_digest IS NULL THEN 0 ELSE 1 END, installation_id=? WHERE id=1',
            [const Uuid().v7()],
          );
          db.execute('PRAGMA user_version = 2');
        });
      }
      service._validateState();
      _openPaths.add(path);
      return service;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  void _configure() {
    _db.execute('PRAGMA trusted_schema=OFF');
    _db.execute('PRAGMA synchronous=FULL');
  }

  T _transaction<T>(T Function() action) {
    _db.execute('BEGIN IMMEDIATE');
    try {
      final result = action();
      _db.execute('COMMIT');
      return result;
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  Row get _meta => _db.select('SELECT * FROM access_meta WHERE id=1').single;
  List<Row> get _owners =>
      _db.select('SELECT * FROM operators WHERE role=?', [_ownerRole]);

  void _validateState({bool legacy = false}) {
    final meta = _meta;
    final owners = _owners;
    final count =
        _db.select('SELECT count(*) AS n FROM operators').single['n'] as int;
    if (count > _maxOperators ||
        (meta['recovery_digest'] == null
            ? count != 0 || meta['epoch'] != 0
            : owners.length != 1 ||
                  owners.single['active'] != 1 ||
                  (meta['epoch'] as int) < 1)) {
      throw const AccessException(AccessIssue.unavailable);
    }
    if (!legacy &&
        ((meta['enabled'] != 0 && meta['enabled'] != 1) ||
            (meta['enabled'] == 1 && meta['recovery_digest'] == null) ||
            (meta['installation_id'] as String).length != 36 ||
            !idleChoices.contains(meta['idle_minutes']))) {
      throw const AccessException(AccessIssue.unavailable);
    }
    final recovery = meta['recovery_digest'] as String?;
    if (recovery != null) verifyDigest(recovery, recovery);
    for (final row in _db.select('SELECT * FROM operators')) {
      validateVerifier(
        row['salt'] as String,
        row['digest'] as String,
        row['version'] as int,
      );
    }
    // Detect missing tables during open, rather than at the next mutation.
    _db.select(
      'SELECT scope, failures, last_seen, blocked_until FROM access_attempts LIMIT 0',
    );
    _db.select(
      'SELECT kind, operator_id, occurred_at FROM access_events LIMIT 0',
    );
  }

  void _ensureOpen() {
    if (_closed) throw const AccessException(AccessIssue.unavailable);
  }

  bool get configured {
    _ensureOpen();
    return _meta['recovery_digest'] != null;
  }

  bool get enabled {
    _ensureOpen();
    return _meta['enabled'] == 1;
  }

  String get installationId {
    _ensureOpen();
    return _meta['installation_id'] as String;
  }

  int get idleMinutes {
    _ensureOpen();
    return _meta['idle_minutes'] as int;
  }

  Future<void> setIdleMinutes({
    required String ownerPassword,
    required int minutes,
  }) => _exclusive(() async {
    if (!idleChoices.contains(minutes)) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    final owner = _owner();
    await _verify(owner, ownerPassword);
    _transaction(() {
      _db.execute('UPDATE access_meta SET idle_minutes=? WHERE id=1', [
        minutes,
      ]);
      _bumpEpoch();
      _event('idle_timeout_changed', owner['id'] as String);
    });
  });

  Future<void> setProtection({
    required String ownerPassword,
    required bool enabled,
  }) => _exclusive(() async {
    final owner = _owner();
    await _verify(owner, ownerPassword);
    if (this.enabled == enabled) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    _transaction(() {
      _db.execute('UPDATE access_meta SET enabled=? WHERE id=1', [
        enabled ? 1 : 0,
      ]);
      _bumpEpoch();
      _event(
        enabled ? 'protection_enabled' : 'protection_disabled',
        owner['id'] as String,
      );
    });
  });

  /// Credential changes invalidate future sessions bound to an older epoch.
  int get epoch {
    _ensureOpen();
    return _meta['epoch'] as int;
  }

  /// Metadata only; no hashes or salts leave this service.
  List<OperatorProfile> profiles() {
    _ensureOpen();
    return List.unmodifiable(
      _db
          .select(
            'SELECT id,name,role,active FROM operators ORDER BY role DESC,name,id',
          )
          .map(_profile),
    );
  }

  OperatorProfile _profile(Row row) => OperatorProfile(
    id: row['id'] as String,
    name: row['name'] as String,
    role: OperatorRole.values.byName(row['role'] as String),
    active: row['active'] == 1,
  );

  int get _now => _clock.nowUtc().millisecondsSinceEpoch;

  Future<T> _exclusive<T>(Future<T> Function() operation) async {
    _ensureOpen();
    if (_busy) throw const AccessException(AccessIssue.busy);
    _busy = true;
    try {
      return await operation();
    } finally {
      _busy = false;
    }
  }

  void close() {
    _ensureOpen();
    if (_busy) throw const AccessException(AccessIssue.busy);
    _db.close();
    _closed = true;
    _openPaths.remove(_path);
  }

  String _name(String value) {
    if (value.length > 160 || value.trim().isEmpty) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    return value.trim();
  }

  void _event(String kind, String id) => _db.execute(
    'INSERT INTO access_events(kind,operator_id,occurred_at) VALUES (?,?,?)',
    [kind, id, _now],
  );

  void _bumpEpoch() =>
      _db.execute('UPDATE access_meta SET epoch=epoch+1 WHERE id=1');

  Future<OperatorProfile> enrollOwner({
    required String name,
    required String password,
    required RecoveryKey recoveryKey,
  }) => _exclusive(() async {
    if (configured || _owners.isNotEmpty) {
      throw const AccessException(AccessIssue.unavailable);
    }
    final profile = OperatorProfile(
      id: const Uuid().v7(),
      name: _name(name),
      role: OperatorRole.owner,
      active: true,
    );
    final salt = newCredentialSalt();
    validateNewCredential(profile.role, password);
    final digest = await deriveCredential(password, salt);
    _transaction(() {
      if (configured || _owners.isNotEmpty) {
        throw const AccessException(AccessIssue.unavailable);
      }
      _insert(profile, salt, digest);
      _db.execute(
        'UPDATE access_meta SET recovery_digest=?,epoch=1,enabled=1 WHERE id=1',
        [recoveryKey.verifier],
      );
      _event('owner_enrolled', profile.id);
    });
    return profile;
  });

  void _insert(OperatorProfile profile, String salt, String digest) =>
      _db.execute('INSERT INTO operators VALUES (?,?,?,?,?,?,?)', [
        profile.id,
        profile.name,
        profile.role.name,
        1,
        salt,
        digest,
        credentialVersion,
      ]);

  Row _operator(String id) {
    if (id.length > 64) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    final rows = _db.select('SELECT * FROM operators WHERE id=? AND active=1', [
      id,
    ]);
    if (rows.length != 1) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    return rows.single;
  }

  Row _owner() {
    final rows = _owners;
    if (!configured || rows.length != 1 || rows.single['active'] != 1) {
      throw const AccessException(AccessIssue.unavailable);
    }
    return rows.single;
  }

  /// Charge before expensive work, so a process crash cannot give free guesses.
  /// A backwards wall clock fails conservatively until corrected. Attempts are
  /// independent for each operator and for the recovery key.
  void _charge(String scope) {
    _transaction(() {
      final now = _now;
      final rows = _db.select('SELECT * FROM access_attempts WHERE scope=?', [
        scope,
      ]);
      final previous = rows.isEmpty ? null : rows.single;
      final last = previous?['last_seen'] as int? ?? now;
      final until = previous?['blocked_until'] as int? ?? now;
      final threshold = last > until ? last : until;
      if (now < threshold) {
        throw AccessException(
          AccessIssue.throttled,
          retryAfter: Duration(milliseconds: threshold - now),
        );
      }
      final old = previous?['failures'] as int? ?? 0;
      final failures = old >= 20 ? 20 : old + 1;
      final seconds = switch (failures) {
        >= 20 => 900,
        >= 15 => 300,
        >= 10 => 120,
        >= 5 => 30,
        _ => 0,
      };
      _db.execute(
        '''INSERT INTO access_attempts VALUES (?,?,?,?)
        ON CONFLICT(scope) DO UPDATE SET failures=excluded.failures,
        last_seen=excluded.last_seen,blocked_until=excluded.blocked_until''',
        [scope, failures, now, now + seconds * 1000],
      );
    });
  }

  void _clearAttempts(String scope) =>
      _db.execute('DELETE FROM access_attempts WHERE scope=?', [scope]);

  Future<void> _verify(Row row, String credential) async {
    final id = row['id'] as String;
    _charge(id);
    if (credential.length > 256) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    final salt = row['salt'] as String;
    final digest = row['digest'] as String;
    validateVerifier(salt, digest, row['version'] as int);
    final actual = await deriveCredential(credential, salt);
    if (!verifyDigest(digest, actual)) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    _clearAttempts(id);
  }

  /// This authenticates a credential; it does not create a workspace session.
  Future<OperatorProfile> authenticate(String id, String credential) =>
      _exclusive(() async {
        final row = _operator(id);
        await _verify(row, credential);
        return _profile(row);
      });

  Future<OperatorProfile> addCashier({
    required String ownerPassword,
    required String name,
    required String pin,
  }) => _exclusive(() async {
    final owner = _owner();
    await _verify(owner, ownerPassword);
    if (profiles().length >= _maxOperators) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    final profile = OperatorProfile(
      id: const Uuid().v7(),
      name: _name(name),
      role: OperatorRole.cashier,
      active: true,
    );
    validateNewCredential(profile.role, pin);
    final salt = newCredentialSalt();
    final digest = await deriveCredential(pin, salt);
    _transaction(() {
      _insert(profile, salt, digest);
      _bumpEpoch();
      _event('cashier_added', profile.id);
    });
    return profile;
  });

  Future<void> resetCashierPin({
    required String ownerPassword,
    required String cashierId,
    required String pin,
  }) => _exclusive(() async {
    await _verify(_owner(), ownerPassword);
    final cashier = _operator(cashierId);
    if (cashier['role'] != OperatorRole.cashier.name) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    validateNewCredential(OperatorRole.cashier, pin);
    final salt = newCredentialSalt();
    final digest = await deriveCredential(pin, salt);
    _transaction(() {
      _replaceCredential(cashierId, salt, digest);
      _bumpEpoch();
      _event('cashier_pin_reset', cashierId);
    });
  });

  Future<void> deactivateCashier({
    required String ownerPassword,
    required String cashierId,
  }) => _exclusive(() async {
    await _verify(_owner(), ownerPassword);
    final cashier = _operator(cashierId);
    if (cashier['role'] != OperatorRole.cashier.name) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    _transaction(() {
      _db.execute('UPDATE operators SET active=0 WHERE id=?', [cashierId]);
      _clearAttempts(cashierId);
      _bumpEpoch();
      _event('cashier_deactivated', cashierId);
    });
  });

  void _replaceCredential(String id, String salt, String digest) {
    _db.execute('UPDATE operators SET salt=?,digest=?,version=? WHERE id=?', [
      salt,
      digest,
      credentialVersion,
      id,
    ]);
    _clearAttempts(id);
  }

  /// The caller must display and confirm the new recovery key BEFORE calling
  /// this method. A failed transaction leaves the old credentials valid.
  Future<void> recoverOwner({
    required String recoveryKey,
    required String newPassword,
    required RecoveryKey newRecoveryKey,
  }) => _exclusive(() async {
    final owner = _owner();
    final id = owner['id'] as String;
    final oldDigest = _meta['recovery_digest'] as String;
    _charge(_recoveryScope);
    final String actual;
    try {
      actual = recoveryVerifier(recoveryKey);
    } on FormatException {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    if (!verifyDigest(oldDigest, actual)) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    validateNewCredential(OperatorRole.owner, newPassword);
    final replacement = newRecoveryKey.verifier;
    if (verifyDigest(oldDigest, replacement)) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    final salt = newCredentialSalt();
    final digest = await deriveCredential(newPassword, salt);
    _transaction(() {
      _replaceCredential(id, salt, digest);
      _db.execute('UPDATE access_meta SET recovery_digest=? WHERE id=1', [
        replacement,
      ]);
      _clearAttempts(_recoveryScope);
      _bumpEpoch();
      _event('owner_recovered', id);
    });
  });

  Future<void> changeOwnerPassword({
    required String ownerPassword,
    required String newPassword,
  }) => _exclusive(() async {
    final owner = _owner();
    await _verify(owner, ownerPassword);
    validateNewCredential(OperatorRole.owner, newPassword);
    final id = owner['id'] as String;
    final salt = newCredentialSalt();
    final digest = await deriveCredential(newPassword, salt);
    _transaction(() {
      _replaceCredential(id, salt, digest);
      _bumpEpoch();
      _event('owner_password_changed', id);
    });
  });

  Future<void> rotateRecoveryKey({
    required String ownerPassword,
    required RecoveryKey newRecoveryKey,
  }) => _exclusive(() async {
    final owner = _owner();
    await _verify(owner, ownerPassword);
    final replacement = newRecoveryKey.verifier;
    if (verifyDigest(_meta['recovery_digest'] as String, replacement)) {
      throw const AccessException(AccessIssue.invalidInput);
    }
    _transaction(() {
      _db.execute('UPDATE access_meta SET recovery_digest=? WHERE id=1', [
        replacement,
      ]);
      _clearAttempts(_recoveryScope);
      _bumpEpoch();
      _event('recovery_rotated', owner['id'] as String);
    });
  });
}
