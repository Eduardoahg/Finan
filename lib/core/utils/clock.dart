import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Offset `server clock − device clock` in ms, measured by the sync engine on
/// every cycle and restored from `app_meta` when the account database opens.
/// Mutable on purpose: one shared instance, read on every stamp.
class ClockSkew {
  ClockSkew([this.ms = 0]);

  int ms;
}

/// Injectable time source so tests can control "now".
///
/// [nowUtcMs] is the stamp for `updated_at`/`deleted_at`: the device clock
/// moved by [skew] toward the server's, so last-write-wins compares stamps
/// from devices whose clocks disagree (ARCHITECTURE §6.2). [now] stays the
/// device's local time: it drives local dates (`occurredOn`, "today").
class Clock {
  const Clock({this.skew});

  final ClockSkew? skew;

  DateTime now() => DateTime.now();

  /// Device clock in UTC ms, without the skew.
  int deviceUtcMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

  int nowUtcMs() => deviceUtcMs() + (skew?.ms ?? 0);
}

final clockSkewProvider = Provider<ClockSkew>((ref) => ClockSkew());

final clockProvider = Provider<Clock>((ref) => Clock(skew: ref.watch(clockSkewProvider)));
