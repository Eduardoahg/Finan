import 'package:finan_app/core/notifications/notice_hub.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

class _Recorder implements NotificationScheduler {
  final calls = <List<ScheduledNotice>>[];
  Duration firstDelay = Duration.zero;

  @override
  Future<void> sync(List<ScheduledNotice> notices) async {
    final delay = calls.isEmpty ? firstDelay : Duration.zero;
    calls.add(notices);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }
}

ScheduledNotice _n(int id, int day) =>
    ScheduledNotice(id: id, at: DateTime(2027, 1, day, 9), title: 't$id', body: 'b$id');

void main() {
  test('no sync until recurring reported; then one sync with both', () async {
    final s = _Recorder();
    final hub = NoticeHub(s);
    await hub.update('loans', [_n(2, 1)]);
    await hub.update('cards', [_n(3, 2)]);
    expect(s.calls, isEmpty);
    await hub.update('recurring', [_n(1, 3)]);
    expect(s.calls, hasLength(1));
    expect(s.calls.single.map((n) => n.id), [2, 3, 1]);
  });

  test('updating one source keeps the others', () async {
    final s = _Recorder();
    final hub = NoticeHub(s);
    await hub.update('recurring', [_n(1, 3)]);
    await hub.update('loans', [_n(2, 1)]);
    expect(s.calls.last.map((n) => n.id), [2, 1]);
    await hub.update('recurring', []);
    expect(s.calls.last.map((n) => n.id), [2]);
  });

  test('caps at 64 keeping the nearest', () async {
    final s = _Recorder();
    final hub = NoticeHub(s);
    await hub.update('recurring', [for (var i = 0; i < 40; i++) _n(i, 20 + i % 5)]);
    await hub.update('loans', [for (var i = 100; i < 140; i++) _n(i, 1 + i % 5)]);
    final out = s.calls.last;
    expect(out, hasLength(NoticeHub.maxScheduled));
    expect(out.every((n) => n.at.day <= 24), isTrue);
    // All 40 loan notices (days 1-5) survive; the latest recurring ones go.
    expect(out.where((n) => n.id >= 100), hasLength(40));
    for (var i = 1; i < out.length; i++) {
      expect(out[i].at.isBefore(out[i - 1].at), isFalse);
    }
  });

  test('concurrent updates from two sources end with both scheduled', () async {
    final s = _Recorder()..firstDelay = const Duration(milliseconds: 30);
    final hub = NoticeHub(s);
    await Future.wait([
      hub.update('recurring', [_n(1, 3)]),
      hub.update('cards', [_n(2, 4)]),
    ]);
    expect(s.calls.last.map((n) => n.id).toSet(), {1, 2});
  });
}
