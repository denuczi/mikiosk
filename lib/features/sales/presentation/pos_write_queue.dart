/// Serializes durable cart edits. A failed edit does not poison the queue.
/// Disposing stops queued work, but never interrupts an admitted write.
final class PosWriteQueue {
  PosWriteQueue({this.capacity = 64}) : assert(capacity > 0);

  final int capacity;
  Future<void> _tail = Future<void>.value();
  int _pending = 0;
  bool _disposed = false;

  bool get busy => _pending != 0;
  Future<void> get settled => _tail;

  /// Null means the edit was not admitted. False means it was skipped or failed.
  Future<bool>? submit(
    Future<void> Function() operation, {
    required bool Function() canStart,
    required void Function() onError,
    required void Function() onBusyChanged,
  }) {
    if (_disposed || _pending >= capacity) return null;
    final wasIdle = _pending++ == 0;
    final result = _tail.then((_) async {
      try {
        if (_disposed || !canStart()) return false;
        await operation();
        return true;
      } on Object {
        if (!_disposed) onError();
        return false;
      } finally {
        _pending--;
        if (!_disposed && !busy) onBusyChanged();
      }
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    if (wasIdle) onBusyChanged();
    return result;
  }

  void dispose() => _disposed = true;
}
