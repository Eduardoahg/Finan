import 'package:finan_app/features/recurring/data/local_notification_scheduler.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePlugin implements NotificationPlugin {
  final pending = <int, String?>{};
  final cancelled = <int>[];
  final scheduled = <({int id, DateTime at, String title, String body, String payload})>[];
  int initCalls = 0;
  bool failInit = false;

  @override
  Future<void> initialize() async {
    initCalls++;
    if (failInit) throw StateError('boom');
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
  }) async {
    scheduled.add((id: id, at: at, title: title, body: body, payload: payload));
    pending[id] = payload;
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
    plugin.pending[9] = '1';
    await scheduler.sync([notice(1, at)]);

    expect(plugin.cancelled, [9]);
    expect(plugin.scheduled.map((s) => s.id), [1]);
    expect(plugin.scheduled.single.payload, '${at.millisecondsSinceEpoch}');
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
