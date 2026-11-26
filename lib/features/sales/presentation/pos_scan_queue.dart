/// A small FIFO for submitted codes, not for keystrokes. Every accepted code
/// gets its own lookup and durable cart operation; repeated codes are valid.
/// Revocation cancels work not yet admitted to the persistence queue.
final class PosScanQueue {
  PosScanQueue({this.capacity = 64}) : assert(capacity > 0);

  final int capacity;
  Future<void> _tail = Future<void>.value();
  int _pending = 0;
  int _generation = 0;
  bool _disposed = false;

  bool get busy => _pending != 0;
  Future<void> get settled => _tail;

  /// A null result means the input was not admitted (full or disposed).
  Future<void>? submit(Future<void> Function(bool Function()) process) {
    if (_disposed || _pending >= capacity) return null;
    final generation = _generation;
    bool current() => !_disposed && generation == _generation;
    _pending++;
    final result = _tail.then((_) async {
      try {
        if (current()) await process(current);
      } finally {
        _pending--;
      }
    });
    // A failed lookup must not poison subsequent scans. Its caller receives
    // the original error and can give specific operator feedback.
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void cancelPending() => _generation++;

  void dispose() {
    _disposed = true;
    cancelPending();
  }
}
