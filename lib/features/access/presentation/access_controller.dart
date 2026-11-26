import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/data/system_clock.dart';
import '../../../core/domain/clock.dart';
import '../data/access_credentials.dart';
import '../data/local_access_service.dart';
import '../domain/access_policy.dart';
import '../domain/commercial_access.dart';

/// A credential check creates a process-local session, never a persisted login.
/// Captured commercial scopes are revoked on every session change.
final class AccessController extends ChangeNotifier {
  AccessController(
    this._service, {
    this._idleTimeout,
    this.onIdle,
    this._clock = const SystemClock(),
  }) {
    _reload();
  }

  final LocalAccessService _service;
  final Clock _clock;
  final Duration? _idleTimeout;
  int _idleMinutes = 5;
  Duration get idleTimeout => _idleTimeout ?? Duration(minutes: _idleMinutes);
  List<int> get idleChoices => LocalAccessService.idleChoices;
  final VoidCallback? onIdle;
  OperatorProfile? _operator;
  int? _epoch;
  int _generation = 0;
  CommercialAccess? _scope;
  bool _disposed = false;
  bool _busy = false;
  bool _configured = false;
  bool _enabled = false;
  bool _unavailable = false;
  bool _credentialChanged = false;
  AccessException? _failure;
  List<OperatorProfile> _profiles = const [];
  Timer? _idle;
  final _idleElapsed = Stopwatch();
  DateTime? _lastActivity;
  bool _expired = false;
  Completer<void>? _pending;

  /// Allows the owner of the database to wait before closing its handle.
  Future<void> get settled => _pending?.future ?? Future<void>.value();

  bool get busy => _busy;
  bool get configured => _configured;
  bool get enabled => _enabled;
  bool get unavailable => _unavailable;
  bool get credentialChanged => _credentialChanged;
  AccessException? get failure => _failure;
  List<OperatorProfile> get profiles => _profiles;

  OperatorProfile? get operator => _operator;
  bool get canManage => _operator?.role == OperatorRole.owner;

  /// A captured scope never acquires a different operator's privileges.
  /// A lock, recovery, credential change or disposal permanently revokes it.
  CommercialAccess commercialScope() {
    final profile = _operator;
    if (profile == null || _disposed || _unavailable || !_enabled) {
      return const CommercialAccess.locked();
    }
    final generation = _generation;
    return _scope ??= CommercialAccess.session(
      profile,
      () =>
          !_disposed &&
          !_unavailable &&
          _generation == generation &&
          _operator?.id == profile.id &&
          !_deadlineExpired(),
      verifyOwner: (password) => _verifyApprovalOwner(generation, password),
    );
  }

  Future<OperationApproval> approveOperation(
    CommercialAccess scope,
    ApprovalRequest request,
    String password,
  ) async {
    if (!identical(scope, commercialScope()) ||
        !scope.canRequest(request.action)) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    return scope.approve(request, password);
  }

  Future<OperatorProfile> _verifyApprovalOwner(
    int generation,
    String password,
  ) async {
    if (_disposed ||
        _unavailable ||
        generation != _generation ||
        _operator?.role != OperatorRole.cashier ||
        checkIdle()) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
    if (_busy) {
      throw const AccessException(AccessIssue.busy);
    }
    final epoch = _epoch;
    _busy = true;
    _pending = Completer<void>();
    try {
      if (epoch != _service.epoch) {
        lock();
        throw const AccessException(AccessIssue.invalidCredential);
      }
      final owner = _service.profiles().singleWhere(
        (profile) => profile.role == OperatorRole.owner && profile.active,
      );
      final verified = await _service.authenticate(owner.id, password);
      if (_disposed || generation != _generation) {
        throw const AccessException(AccessIssue.invalidCredential);
      }
      if (epoch != _service.epoch) {
        lock();
        throw const AccessException(AccessIssue.invalidCredential);
      }
      if (!activity()) {
        throw const AccessException(AccessIssue.invalidCredential);
      }
      return verified;
    } on AccessException catch (error) {
      if (!_disposed && error.issue == AccessIssue.unavailable) {
        _clearSession();
        _unavailable = true;
        _profiles = const [];
      }
      rethrow;
    } catch (_) {
      if (!_disposed) {
        _clearSession();
        _unavailable = true;
        _profiles = const [];
      }
      throw const AccessException(AccessIssue.unavailable);
    } finally {
      _busy = false;
      _pending?.complete();
      _pending = null;
      if (!_disposed) notifyListeners();
    }
  }

  void _reload() {
    try {
      _configured = _service.configured;
      _enabled = _service.enabled;
      _idleMinutes = _service.idleMinutes;
      _profiles = _service.profiles();
      if (_operator != null && _epoch != _service.epoch) {
        _clearSession();
      }
      _unavailable = false;
    } catch (_) {
      _clearSession();
      _profiles = const [];
      _unavailable = true;
    }
  }

  void _clearSession() {
    _generation++;
    _scope = null;
    _operator = null;
    _epoch = null;
    _idle?.cancel();
    _idle = null;
    _idleElapsed
      ..stop()
      ..reset();
    _lastActivity = null;
    _expired = false;
  }

  /// Account administration uses a fresh commercial scope on return, even
  /// when the authenticated owner has not changed.
  void revokeCommercialScope() {
    _generation++;
    _scope = null;
  }

  void lock() {
    if (_disposed) {
      return;
    }
    _clearSession();
    _failure = null;
    _credentialChanged = false;
    notifyListeners();
  }

  /// Check the deadline before accepting activity. A delayed timer or a
  /// suspended desktop must not allow the next key to renew an expired session.
  bool _deadlineExpired() {
    final last = _lastActivity;
    if (_disposed || _operator == null || last == null) return false;
    // Latch expiration independently of the UI transition or timer delivery.
    // No listeners are notified from a repository permission check.
    if (_idleElapsed.elapsed >= idleTimeout ||
        _clock.nowUtc().difference(last) >= idleTimeout) {
      _expired = true;
    }
    return _expired;
  }

  bool checkIdle() {
    if (!_deadlineExpired()) return false;
    (onIdle ?? lock)();
    return true;
  }

  /// Called by input events, not by rebuilds. Only authenticated sessions
  /// have an idle timer. Returns false if the input must not renew the session.
  bool activity() {
    if (_disposed) return false;
    if (_operator == null) return true;
    if (checkIdle()) return false;
    _lastActivity = _clock.nowUtc();
    _idleElapsed
      ..reset()
      ..start();
    _idle?.cancel();
    _idle = Timer(idleTimeout, _onIdleTimer);
    return true;
  }

  void _onIdleTimer() {
    if (!checkIdle()) retryIdle();
  }

  void retryIdle() {
    if (_disposed || _operator == null) return;
    _idle?.cancel();
    _idle = Timer(const Duration(seconds: 10), _onIdleTimer);
  }

  void _requireOwner() {
    if (!canManage || checkIdle() || _epoch != _service.epoch) {
      throw const AccessException(AccessIssue.invalidCredential);
    }
  }

  Future<bool> _run(Future<void> Function(int generation) operation) async {
    if (_disposed || _busy || _unavailable) {
      return false;
    }
    _reload();
    if (_unavailable) {
      notifyListeners();
      return false;
    }
    _busy = true;
    _pending = Completer<void>();
    _failure = null;
    _credentialChanged = false;
    final generation = _generation;
    notifyListeners();
    try {
      if (_disposed || generation != _generation) {
        return false;
      }
      await operation(generation);
      if (_disposed) {
        return false;
      }
      _reload();
      return !_unavailable;
    } on AccessException catch (error) {
      if (!_disposed) {
        if (error.issue == AccessIssue.unavailable) {
          _clearSession();
          _unavailable = true;
          _profiles = const [];
        }
        if (generation == _generation || _unavailable) _failure = error;
      }
      return false;
    } catch (_) {
      if (!_disposed) {
        _clearSession();
        _unavailable = true;
        _failure = const AccessException(AccessIssue.unavailable);
      }
      return false;
    } finally {
      _busy = false;
      _pending?.complete();
      _pending = null;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> unlock(String id, String credential) async =>
      (await _run((generation) async {
        if (_operator != null || !_configured) {
          throw const AccessException(AccessIssue.invalidInput);
        }
        final profile = await _service.authenticate(id, credential);
        if (_disposed || generation != _generation) {
          return;
        }
        if (!_enabled && profile.role != OperatorRole.owner) {
          throw const AccessException(AccessIssue.invalidCredential);
        }
        _epoch = _service.epoch;
        _operator = profile;
        activity();
      })) &&
      _operator != null;

  Future<bool> enroll(String name, String password, RecoveryKey key) =>
      _run((_) async {
        if (_configured) {
          throw const AccessException(AccessIssue.invalidInput);
        }
        await _service.enrollOwner(
          name: name,
          password: password,
          recoveryKey: key,
        );
        if (!_disposed) _credentialChanged = true;
      });

  Future<bool> recover(String key, String password, RecoveryKey replacement) =>
      _run((_) async {
        if (!_configured || _operator != null) {
          throw const AccessException(AccessIssue.invalidInput);
        }
        await _service.recoverOwner(
          recoveryKey: key,
          newPassword: password,
          newRecoveryKey: replacement,
        );
        if (!_disposed) _credentialChanged = true;
      });

  Future<bool> _manage(Future<void> Function() operation) => _run((_) async {
    _requireOwner();
    await operation();
    // Every credential mutation increments the persistent epoch. Deliberately
    // require a fresh login instead of silently renewing administrative access.
    if (!_disposed) {
      _clearSession();
      _credentialChanged = true;
    }
  });

  Future<bool> addCashier(String password, String name, String pin) => _manage(
    () async {
      await _service.addCashier(ownerPassword: password, name: name, pin: pin);
    },
  );

  Future<bool> resetPin(String password, String id, String pin) => _manage(
    () => _service.resetCashierPin(
      ownerPassword: password,
      cashierId: id,
      pin: pin,
    ),
  );

  Future<bool> deactivate(String password, String id) => _manage(
    () => _service.deactivateCashier(ownerPassword: password, cashierId: id),
  );

  Future<bool> changePassword(String password, String replacement) => _manage(
    () => _service.changeOwnerPassword(
      ownerPassword: password,
      newPassword: replacement,
    ),
  );

  Future<bool> rotateKey(String password, RecoveryKey key) => _manage(
    () => _service.rotateRecoveryKey(
      ownerPassword: password,
      newRecoveryKey: key,
    ),
  );

  Future<bool> setIdleMinutes(String password, int minutes) => _manage(
    () => _service.setIdleMinutes(ownerPassword: password, minutes: minutes),
  );

  Future<bool> setProtection(String password, {required bool enabled}) =>
      _manage(
        () => _service.setProtection(ownerPassword: password, enabled: enabled),
      );

  @override
  void dispose() {
    _disposed = true;
    _clearSession();
    super.dispose();
  }
}
