import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable time source so tests can control "now".
class Clock {
  const Clock();
  DateTime now() => DateTime.now();
  int nowUtcMs() => DateTime.now().toUtc().millisecondsSinceEpoch;
}

final clockProvider = Provider<Clock>((ref) => const Clock());
