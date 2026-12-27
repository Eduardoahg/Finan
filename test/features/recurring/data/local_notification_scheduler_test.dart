import 'package:finan_app/features/recurring/data/local_notification_scheduler.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePlugin implements NotificationPlugin {
  /// Models Windows when false: null payloads, no replace-by-id.
  bool diffableMode = true;
  final windowsToasts = <int>[];
  final pending = <int, String?>{};
  final cancelled = <int>[];
  final scheduled = <({int id, DateTime at, String title, String body, String payload})>[];
  int initCalls = 0;

  /// The exact alarm permission of Android.
  bool exactAllowed = false;
  bool failExactCheck = false;
  final exact = <int, bool>{};
  bool failInit = false;

  @override
  Future<void> initialize() async {
    initCalls++;
    if (failInit) throw StateError('boom');
  }

  @override
  bool get diffable => diffableMode;

  @override
  Future<void> cancelAll() async {
    cancelledAll++;
    pending.clear();
    windowsToasts.clear();
  }

  int cancelledAll = 0;

  @override
  Future<bool> canScheduleExact() async {
    if (failExactCheck) throw StateError('boom');
    return exactAllowed;
  }

  @override
  Future<Map<int, String?>> pendingPayloads() async => Map.of(pending);

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    pending.remove(id);
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String payload,
    required bool exact,
  }) async {
    this.exact[id] = exact;
    scheduled.add((id: id, at: at, title: title, body: body, payload: payload));
    pending[id] = payload;
    windowsToasts.add(id);
  }
}

void main() {
  final now = DateTime(2026, 12, 10, 8);
  final at = DateTime(2026, 12, 12, 9);
  ScheduledNotice notice(int id, DateTime when) =>
      ScheduledNotice(id: id, at: when, title: 't$id', body: 'b$id');

  late _FakePlugin plugin;
  late LocalNotificationScheduler scheduler;

  setUp(() {
    plugin = _FakePlugin();
    scheduler = LocalNotificationScheduler(plugin, now: () => now);
  });

  test('schedules new notices and cancels absent ones', () async {
    plugin.pending[9] = '1|0';
    await scheduler.sync([notice(1, at)]);

    expect(plugin.cancelled, [9]);
    expect(plugin.scheduled.map((s) => s.id), [1]);
    expect(plugin.scheduled.single.payload, startsWith('${at.millisecondsSinceEpoch}|'));
  });

  test('does not reschedule ids already pending with the same time', () async {
    await scheduler.sync([notice(1, at)]);
    plugin.scheduled.clear();
    await scheduler.sync([notice(1, at)]);

    expect(plugin.scheduled, isEmpty);
    expect(plugin.cancelled, isEmpty);
  });

  test('reschedules when the time changed', () async {
    await scheduler.sync([notice(1, at)]);
    plugin.scheduled.clear();
    await scheduler.sync([notice(1, at.add(const Duration(days: 1)))]);

    expect(plugin.scheduled.map((s) => s.id), [1]);
  });

  test('same id and time but changed body reschedules; same body is untouched', () async {
    await scheduler.sync([notice(1, at)]);
    plugin.scheduled.clear();
    plugin.cancelled.clear();
    await scheduler.sync([ScheduledNotice(id: 1, at: at, title: 't1', body: 'other')]);

    expect(plugin.cancelled, [1]);
    expect(plugin.scheduled.map((s) => s.id), [1]);
    expect(plugin.scheduled.single.payload, isNot(contains('other')));

    plugin.scheduled.clear();
    plugin.cancelled.clear();
    await scheduler.sync([ScheduledNotice(id: 1, at: at, title: 't1', body: 'other')]);
    expect(plugin.scheduled, isEmpty);
    expect(plugin.cancelled, isEmpty);
  });

  test('non-diffable platform (Windows): cancelAll then full list, no duplicates', () async {
    plugin.diffableMode = false;
    await scheduler.sync([notice(1, at), notice(2, at)]);
    await scheduler.sync([notice(1, at), notice(2, at)]);
    expect(plugin.windowsToasts..sort(), [1, 2]);

    await scheduler.sync([notice(2, at)]);
    expect(plugin.windowsToasts, [2]);
  });

  test('concurrent syncs run one after another (Windows: no duplicates)', () async {
    plugin.diffableMode = false;
    await Future.wait([
      scheduler.sync([notice(1, at), notice(2, at)]),
      scheduler.sync([notice(1, at), notice(2, at)]),
    ]);

    expect(plugin.windowsToasts, [1, 2]);
  });

  test('exact only with the permission; a failed check means inexact', () async {
    await scheduler.sync([notice(1, at)]);
    expect(plugin.exact, {1: false});

    plugin.failExactCheck = true;
    await scheduler.sync([notice(1, at), notice(2, at)]);
    expect(plugin.exact, {1: false, 2: false});
  });

  test('granting or losing the permission reschedules what is pending', () async {
    await scheduler.sync([notice(1, at)]);
    plugin
      ..exactAllowed = true
      ..scheduled.clear();
    await scheduler.sync([notice(1, at)]);
    expect(plugin.scheduled.map((s) => s.id), [1]);
    expect(plugin.exact, {1: true});

    plugin.scheduled.clear();
    await scheduler.sync([notice(1, at)]);
    expect(plugin.scheduled, isEmpty);

    plugin.exactAllowed = false;
    await scheduler.sync([notice(1, at)]);
    expect(plugin.scheduled.map((s) => s.id), [1]);
    expect(plugin.exact, {1: false});
  });

  test('skips notices in the past', () async {
    await scheduler.sync([notice(1, now.subtract(const Duration(hours: 1)))]);

    expect(plugin.scheduled, isEmpty);
  });

  test('initializes once and never throws when init fails', () async {
    plugin.failInit = true;
    await scheduler.sync([notice(1, at)]);
    await scheduler.sync([notice(1, at)]);

    expect(plugin.initCalls, 1);
    expect(plugin.scheduled, isEmpty);
  });
}
