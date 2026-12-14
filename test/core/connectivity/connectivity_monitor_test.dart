import 'dart:async';

import 'package:finan_app/core/connectivity/connectivity_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

// Real (short) intervals: the monitor uses plain `Timer`s, and running it in
// the widget-test fake zone hangs on stream cancellation.
const _online = Duration(milliseconds: 40);
const _offline = Duration(milliseconds: 20);

ConnectivityMonitor _monitor(Future<bool> Function() probe) =>
    ConnectivityMonitor(probe, onlineInterval: _online, offlineInterval: _offline);

Future<void> _wait(Duration d) => Future<void>.delayed(d);

/// Waits until [cond] holds, up to 2 s.
Future<void> _until(bool Function() cond) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!cond()) {
    if (DateTime.now().isAfter(deadline)) fail('condition not met in time');
    await _wait(const Duration(milliseconds: 5));
  }
}

void main() {
  test('probe true emits true once, no duplicates, keeps probing', () async {
    var calls = 0;
    final monitor = _monitor(() async {
      calls++;
      return true;
    });
    final seen = <bool>[];
    final sub = monitor.watchOnline().listen(seen.add);
    await _until(() => calls >= 3);
    expect(seen, [true]);
    await sub.cancel();
    monitor.dispose();
  });

  test('probe false emits false, then true on recovery', () async {
    var up = false;
    final monitor = _monitor(() async => up);
    final seen = <bool>[];
    final sub = monitor.watchOnline().listen(seen.add);
    await _until(() => seen.length == 2);
    expect(seen, [true, false]);
    up = true;
    await _until(() => seen.length == 3);
    expect(seen, [true, false, true]);
    await sub.cancel();
    monitor.dispose();
  });

  test('a throwing probe counts as offline', () async {
    final monitor = _monitor(() async => throw StateError('boom'));
    final seen = <bool>[];
    final sub = monitor.watchOnline().listen(seen.add);
    await _until(() => seen.length == 2);
    expect(seen, [true, false]);
    await sub.cancel();
    monitor.dispose();
  });

  test('new listener gets the latest value replayed', () async {
    var calls = 0;
    final monitor = _monitor(() async {
      calls++;
      return false;
    });
    await _until(() => calls >= 1);
    await _wait(const Duration(milliseconds: 5));
    final seen = <bool>[];
    final sub = monitor.watchOnline().listen(seen.add);
    await _until(() => seen.isNotEmpty);
    expect(seen.first, isFalse);
    await sub.cancel();
    monitor.dispose();
  });

  test('checkNow probes immediately', () async {
    var calls = 0;
    final monitor = ConnectivityMonitor(() async {
      calls++;
      return true;
    }, onlineInterval: const Duration(hours: 1));
    await _until(() => calls == 1);
    await monitor.checkNow();
    expect(calls, 2);
    monitor.dispose();
  });

  test('no probes run after pause', () async {
    var calls = 0;
    final monitor = _monitor(() async {
      calls++;
      return true;
    });
    await _until(() => calls >= 1);
    monitor.pause();
    final before = calls;
    await _wait(const Duration(milliseconds: 150));
    expect(calls, before);
    monitor.dispose();
  });

  test('an in-flight probe finishing after pause does not emit or reschedule', () async {
    var calls = 0;
    final gate = Completer<bool>();
    final monitor = _monitor(() {
      calls++;
      return calls == 1 ? Future<bool>.value(true) : gate.future;
    });
    final seen = <bool>[];
    final sub = monitor.watchOnline().listen(seen.add);
    await _until(() => calls >= 2); // second probe is in flight
    monitor.pause();
    gate.complete(false);
    await _wait(const Duration(milliseconds: 150));
    expect(seen, [true]);
    expect(calls, 2);
    await sub.cancel();
    monitor.dispose();
  });

  test('checkNow after pause probes and resumes scheduling', () async {
    var calls = 0;
    final monitor = _monitor(() async {
      calls++;
      return true;
    });
    await _until(() => calls >= 1);
    monitor.pause();
    final before = calls;
    await monitor.checkNow();
    expect(calls, before + 1);
    await _until(() => calls >= before + 3);
    monitor.dispose();
  });

  test('no probes after dispose', () async {
    var calls = 0;
    final monitor = _monitor(() async {
      calls++;
      return true;
    });
    await _until(() => calls >= 1);
    monitor.dispose();
    final before = calls;
    await _wait(const Duration(milliseconds: 150));
    await monitor.checkNow();
    expect(calls, before);
  });
}
