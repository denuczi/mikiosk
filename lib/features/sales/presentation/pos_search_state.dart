import 'dart:async';

/// Owns the debounce and revision of text edits and scanner submissions.
/// The screen owns focus, the selected category and visible page.
final class PosSearchState {
  PosSearchState({this.delay = const Duration(milliseconds: 140)});

  final Duration delay;
  Timer? _timer;
  int _revision = 0;
  bool _disposed = false;

  int get revision => _revision;

  void schedule(String text, void Function(String) apply) {
    if (_disposed) return;
    final revision = beginSubmission();
    _timer = Timer(delay, () {
      if (!_disposed && revision == _revision) apply(text.trim());
    });
  }

  int beginSubmission() {
    _timer?.cancel();
    return ++_revision;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
