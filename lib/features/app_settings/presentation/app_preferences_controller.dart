import 'package:flutter/foundation.dart';

import '../domain/app_preferences_repository.dart';
import '../../../core/domain/app_preferences.dart';

/// Publishes only committed settings. A failed disk write does not update UI.
final class AppPreferencesController extends ValueNotifier<AppPreferences> {
  AppPreferencesController({
    AppPreferences initial = const AppPreferences(),
    this.repository,
    this.readFailure = false,
  }) : super(initial);

  final AppPreferencesRepository? repository;
  bool readFailure;
  Future<void> _pending = Future<void>.value();
  bool _disposed = false;

  Future<void> update(AppPreferences Function(AppPreferences) change) {
    final Future<void> result = _pending.then<void>((_) async {
      if (_disposed) throw StateError('Preferences controller is disposed');
      if (readFailure) {
        throw StateError('Preferences must be recovered before updating');
      }
      final next = change(value);
      if (next == value) return;
      await repository?.save(next);
      if (!_disposed) value = next;
    });
    _pending = result.then(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<void> resetCorruptPreferences() {
    final Future<void> result = _pending.then<void>((_) async {
      if (_disposed) throw StateError('Preferences controller is disposed');
      const defaults = AppPreferences();
      await repository?.save(defaults);
      if (!_disposed) {
        readFailure = false;
        value = defaults;
      }
    });
    _pending = result.then(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
