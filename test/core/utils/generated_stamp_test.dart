import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/generated_stamp.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final due = DateTime.utc(2026, 12, 15).millisecondsSinceEpoch;

  test('is past wherever the due date has begun, and the same on every device', () {
    final stamp = GeneratedStamp.of(dueOn: '2026-12-15', sourceUpdatedAt: due * 2);
    expect(stamp, due - const Duration(hours: 14).inMilliseconds);
  });

  test('never passes the stamp of its source', () {
    expect(GeneratedStamp.of(dueOn: '2026-12-15', sourceUpdatedAt: 500), 500);
  });

  test('observing a stamp keeps later ones above it without changing it', () {
    final clock = Clock(skew: ClockSkew());
    final ahead = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch;
    clock.observe(ahead);
    expect(clock.nowUtcMs(), ahead + 1);
  });
}
