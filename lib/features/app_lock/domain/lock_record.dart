import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

import 'auto_lock_policy.dart';

part 'lock_record.freezed.dart';

/// Argon2id hash of a PIN with everything needed to compute it again.
/// [salt] and [hash] are base64.
@freezed
abstract class PinHash with _$PinHash {
  const factory PinHash({
    required String salt,
    required String hash,
    required int memoryKib,
    required int iterations,
    required int lanes,
  }) = _PinHash;
}

/// Lock of one account on this device. It holds no PIN, only its hash.
@freezed
abstract class LockRecord with _$LockRecord {
  const factory LockRecord({
    /// Null in a build without cloud.
    required String? userId,
    required PinHash pin,

    /// Wrong PINs in a row.
    @Default(0) int failures,

    /// When the current wait began, in device ms.
    int? blockedAtMs,
    @Default(false) bool biometrics,
    @Default(AutoLockDelay.oneMinute) AutoLockDelay delay,

    /// Cover the app while its window is not in front (Windows and Web).
    @Default(true) bool hideOnBlur,
  }) = _LockRecord;

  const LockRecord._();

  static const int _version = 1;

  String encode() => jsonEncode({
    'v': _version,
    'userId': userId,
    'pin': {
      'salt': pin.salt,
      'hash': pin.hash,
      'memoryKib': pin.memoryKib,
      'iterations': pin.iterations,
      'lanes': pin.lanes,
    },
    'failures': failures,
    'blockedAtMs': blockedAtMs,
    'biometrics': biometrics,
    'delay': delay.name,
    'hideOnBlur': hideOnBlur,
  });

  /// Null for anything that is not a complete record of this version.
  static LockRecord? tryParse(String text) {
    try {
      final json = jsonDecode(text);
      if (json
          case {
            'v': _version,
            'userId': final String? userId,
            'pin': {
              'salt': final String salt,
              'hash': final String hash,
              'memoryKib': final int memoryKib,
              'iterations': final int iterations,
              'lanes': final int lanes,
            },
            'failures': final int failures,
            'blockedAtMs': final int? blockedAtMs,
            'biometrics': final bool biometrics,
            'delay': final String delay,
            'hideOnBlur': final bool hideOnBlur,
          }
          when failures >= 0 && memoryKib > 0 && iterations > 0 && lanes > 0) {
        if (base64Decode(salt).isEmpty || base64Decode(hash).isEmpty) return null;
        return LockRecord(
          userId: userId,
          pin: PinHash(
            salt: salt,
            hash: hash,
            memoryKib: memoryKib,
            iterations: iterations,
            lanes: lanes,
          ),
          failures: failures,
          blockedAtMs: blockedAtMs,
          biometrics: biometrics,
          delay: AutoLockDelay.values.byName(delay),
          hideOnBlur: hideOnBlur,
        );
      }
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
    return null;
  }
}
