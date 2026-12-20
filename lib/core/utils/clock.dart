import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stamp state shared by every [Clock] of the app and by the sync engine:
/// the offset `server clock − device clock` and the highest stamp issued.
///
/// Stamps never go backwards, even when the skew is measured again, the
/// device clock is changed, or NTP corrects it. Otherwise a new edit could
/// carry an `updated_at` older than an earlier edit of the same row that the
/// server already holds, and `sync_guard` would drop it.
class ClockSkew {
  ClockSkew([this._ms = 0]);

  int _ms;
  bool _measured = false;
  int _highWaterMs = 0;

  /// Current offset in ms.
  int get ms => _ms;

  /// Highest stamp issued (or restored) so far.
  int get highWaterMs => _highWaterMs;

  /// A fresh measurement by the sync engine. Always wins over [restore].
  void measured(int ms) {
    _ms = ms;
    _measured = true;
  }

  /// Values saved by an earlier session. The skew is ignored once a
  /// measurement exists; the high-water mark only ever grows.
  void restore({int? skewMs, int? highWaterMs}) {
    if (skewMs != null && !_measured) _ms = skewMs;
    if (highWaterMs != null && highWaterMs > _highWaterMs) _highWaterMs = highWaterMs;
  }

  /// Next stamp for a device reading of [deviceMs]: the corrected time, or
  /// one past the last stamp if that is later.
  int stamp(int deviceMs) {
    final corrected = deviceMs + _ms;
    final next = corrected > _highWaterMs ? corrected : _highWaterMs + 1;
    _highWaterMs = next;
    return next;
  }
}

/// Injectable time source so tests can control "now".
///
/// [nowUtcMs] is the stamp for `updated_at`/`deleted_at`: the device clock
/// moved by the [skew] toward the server's and never below an earlier stamp,
/// so last-write-wins compares stamps from devices whose clocks disagree
/// (ARCHITECTURE §6.2). [now] stays the device's local time: it drives local
/// dates (`occurredOn`, "today").
class Clock {
  const Clock({this.skew});

  final ClockSkew? skew;

  DateTime now() => DateTime.now();

  /// Device clock in UTC ms, without the skew.
  int deviceUtcMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

  /// Notes a stamp written without this clock (see `GeneratedStamp`): later
  /// stamps stay above it, and it is not changed itself.
  void observe(int stampMs) => skew?.restore(highWaterMs: stampMs);

  int nowUtcMs() => skew?.stamp(deviceUtcMs()) ?? deviceUtcMs();
}

final clockSkewProvider = Provider<ClockSkew>((ref) => ClockSkew());

final clockProvider = Provider<Clock>((ref) => Clock(skew: ref.watch(clockSkewProvider)));
