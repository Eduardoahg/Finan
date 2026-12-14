import 'dart:async';

/// Tracks whether the server is reachable by running [probe] periodically.
///
/// Starts optimistic (`true`) so the UI never flashes an offline state on
/// launch. Probes more often while offline so recovery is noticed quickly.
class ConnectivityMonitor {
  ConnectivityMonitor(
    this._probe, {
    this.onlineInterval = const Duration(seconds: 60),
    this.offlineInterval = const Duration(seconds: 15),
  }) {
    _schedule(Duration.zero);
  }

  final Future<bool> Function() _probe;
  final Duration onlineInterval;
  final Duration offlineInterval;

  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  bool _online = true;
  bool _disposed = false;
  Timer? _timer;
  int _generation = 0;

  /// Emits the latest value on listen, then only when it changes.
  Stream<bool> watchOnline() {
    late final StreamController<bool> controller;
    StreamSubscription<bool>? source;
    controller = StreamController<bool>(
      onListen: () {
        controller.add(_online);
        source = _changes.stream.listen(controller.add, onDone: controller.close);
      },
      onCancel: () {
        unawaited(source?.cancel());
        source = null;
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  /// Probes right now and restarts the periodic schedule.
  Future<void> checkNow() => _run();

  /// Stops probing (app in background). An in-flight probe result is dropped.
  /// [checkNow] resumes normal scheduling.
  void pause() {
    _generation++;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    unawaited(_changes.close());
  }

  void _schedule(Duration delay) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(_run()));
  }

  Future<void> _run() async {
    if (_disposed) return;
    _timer?.cancel();
    _timer = null;
    final generation = ++_generation;
    bool result;
    try {
      result = await _probe();
    } on Object {
      result = false;
    }
    // A newer probe started meanwhile (checkNow); let it own the schedule.
    if (_disposed || generation != _generation) return;
    if (result != _online) {
      _online = result;
      _changes.add(result);
    }
    _schedule(_online ? onlineInterval : offlineInterval);
  }
}
