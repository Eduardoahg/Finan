import 'dart:convert';

import 'package:finan_app/features/app_lock/domain/attempt_policy.dart';
import 'package:finan_app/features/app_lock/domain/auto_lock_policy.dart';
import 'package:finan_app/features/app_lock/domain/lock_record.dart';
import 'package:finan_app/features/app_lock/domain/pin_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PinPolicy', () {
    for (final (pin, problem) in [
      ('', PinProblem.length),
      ('12345', PinProblem.length),
      ('1234567', PinProblem.length),
      ('12345a', PinProblem.length),
      ('١٢٣٤٥٧', PinProblem.length),
      ('111111', PinProblem.repeated),
      ('123456', PinProblem.sequence),
      ('654321', PinProblem.sequence),
      ('135790', null),
      ('112233', null),
    ]) {
      test('"$pin" -> $problem', () => expect(PinPolicy.check(pin), problem));
    }
  });

  group('AttemptPolicy', () {
    test('waits grow from the fifth failure', () {
      expect(
        [for (var n = 0; n <= 10; n++) AttemptPolicy.waitAfter(n).inSeconds],
        [
          0, 0, 0, 0, 0, 30, 60, 300, 900, 3600, 3600, //
        ],
      );
    });

    test('tells how many attempts are left before the first wait', () {
      expect([for (var n = 0; n <= 6; n++) AttemptPolicy.attemptsLeft(n)], [5, 4, 3, 2, 1, 0, 0]);
    });

    Duration remaining(int now) =>
        AttemptPolicy.remaining(failures: 5, blockedAtMs: 100000, nowMs: now);

    test('counts the wait down', () {
      expect(remaining(100000), const Duration(seconds: 30));
      expect(remaining(129999), const Duration(milliseconds: 1));
      expect(remaining(130000), Duration.zero);
    });

    test('a clock moved back restarts the wait', () {
      expect(remaining(50000), const Duration(seconds: 30));
    });

    test('no wait without enough failures', () {
      expect(AttemptPolicy.remaining(failures: 4, blockedAtMs: null, nowMs: 1), Duration.zero);
    });
  });

  group('AutoLockPolicy', () {
    bool lock(int now, [AutoLockDelay d = AutoLockDelay.oneMinute]) =>
        AutoLockPolicy.shouldLock(leftAtMs: 1000, nowMs: now, after: d.duration);

    test('locks once the time passed', () {
      expect(lock(60999), isFalse);
      expect(lock(61000), isTrue);
      expect(lock(1000, AutoLockDelay.immediately), isTrue);
    });

    test('locks when the clock went back', () => expect(lock(999), isTrue));
  });

  group('LockRecord', () {
    const record = LockRecord(
      userId: 'u1',
      pin: PinHash(salt: 'c2FsdA==', hash: 'aGFzaA==', memoryKib: 19456, iterations: 2, lanes: 1),
      failures: 5,
      blockedAtMs: 123,
      biometrics: true,
      delay: AutoLockDelay.fiveMinutes,
      hideOnBlur: false,
    );

    test('round trip', () => expect(LockRecord.tryParse(record.encode()), record));

    test('keeps a null account and no wait', () {
      const local = LockRecord(
        userId: null,
        pin: PinHash(salt: 'c2FsdA==', hash: 'aGFzaA==', memoryKib: 8, iterations: 1, lanes: 1),
      );
      expect(LockRecord.tryParse(local.encode()), local);
    });

    test('anything malformed is null', () {
      final json = jsonDecode(record.encode()) as Map<String, dynamic>;
      for (final bad in [
        '',
        '[]',
        '{}',
        jsonEncode({...json, 'v': 2}),
        jsonEncode({...json}..remove('pin')),
        jsonEncode({...json, 'failures': '5'}),
        jsonEncode({...json, 'failures': -1}),
        jsonEncode({...json, 'delay': 'never'}),
        jsonEncode({
          ...json,
          'pin': {...json['pin'] as Map<String, dynamic>, 'hash': ''},
        }),
        jsonEncode({
          ...json,
          'pin': {...json['pin'] as Map<String, dynamic>, 'salt': '%%'},
        }),
      ]) {
        expect(LockRecord.tryParse(bad), isNull, reason: bad);
      }
    });
  });
}
