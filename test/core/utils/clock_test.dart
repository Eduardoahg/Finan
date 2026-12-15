import 'package:finan_app/core/utils/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stamps add the skew', () {
    final skew = ClockSkew()..measured(500);
    expect(skew.stamp(1000), 1500);
    expect(skew.stamp(2000), 2500);
  });

  test('stamps never go backwards when the skew or the device clock drops', () {
    final skew = ClockSkew()..measured(10000);
    expect(skew.stamp(1000), 11000);
    skew.measured(0);
    expect(skew.stamp(1001), 11001);
    expect(skew.stamp(500), 11002);
    expect(skew.stamp(20000), 20000);
  });

  test('restore keeps a measured skew and only raises the high-water mark', () {
    final skew = ClockSkew()..restore(skewMs: 300, highWaterMs: 5000);
    expect(skew.ms, 300);
    expect(skew.stamp(0), 5001);
    skew
      ..measured(-20)
      ..restore(skewMs: 300, highWaterMs: 10);
    expect(skew.ms, -20);
    expect(skew.highWaterMs, 5001);
  });

  test('Clock.nowUtcMs uses the shared stamp state', () {
    final skew = ClockSkew(1 << 40);
    final clock = Clock(skew: skew);
    final a = clock.nowUtcMs();
    final b = clock.nowUtcMs();
    expect(b, greaterThan(a));
    expect(skew.highWaterMs, b);
  });
}
