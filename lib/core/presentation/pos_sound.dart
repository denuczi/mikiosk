import 'dart:async';

import 'package:flutter/services.dart';

/// Best-effort native feedback. Never participate in the cart transaction.
final class PosSound {
  static const channel = MethodChannel('io.github.denuczi.mikiosk/pos_sound');
  Timer? _deadline;
  Completer<void>? _stop;
  bool _disposed = false;

  Future<void> play() async {
    if (_disposed || _stop != null) return;
    final stop = Completer<void>();
    _stop = stop;
    _deadline = Timer(const Duration(seconds: 1), stop.complete);
    try {
      // Race the native reply against a cancellable deadline. A late reply
      // cannot change the state of a newer request.
      await Future.any<void>([channel.invokeMethod<void>('play'), stop.future]);
    } on MissingPluginException {
      // Unsupported platforms and widget tests have no native handler.
    } on PlatformException {
      // Muted or unavailable audio must not interrupt a sale.
    } finally {
      _deadline?.cancel();
      _deadline = null;
      _stop = null;
    }
  }

  void dispose() {
    _disposed = true;
    _deadline?.cancel();
    final stop = _stop;
    if (stop != null && !stop.isCompleted) {
      stop.complete();
    }
  }
}
