import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import '../domain/lock_record.dart';
import '../domain/pin_hasher.dart';

/// Argon2id in pure Dart, outside the UI isolate (on Web there is only one).
class Argon2PinHasher implements PinHasher {
  /// The cost keeps a check under a second in a browser, where it blocks the
  /// page. A bigger one would not protect six digits: the waits do.
  const Argon2PinHasher({this.memoryKib = 8192, this.iterations = 2});

  final int memoryKib;
  final int iterations;

  static const int _saltBytes = 16;
  static const int _hashBytes = 32;

  @override
  Future<PinHash> hash(String pin) async {
    final random = Random.secure();
    final salt = base64Encode([for (var i = 0; i < _saltBytes; i++) random.nextInt(256)]);
    final bare = PinHash(
      salt: salt,
      hash: '',
      memoryKib: memoryKib,
      iterations: iterations,
      lanes: 1,
    );
    return bare.copyWith(hash: base64Encode(await compute(_derive, (pin, bare, _hashBytes))));
  }

  @override
  Future<bool> verify(String pin, PinHash expected) async {
    final stored = base64Decode(expected.hash);
    final actual = await compute(_derive, (pin, expected, stored.length));
    var diff = actual.length ^ stored.length;
    for (var i = 0; i < actual.length && i < stored.length; i++) {
      diff |= actual[i] ^ stored[i];
    }
    return diff == 0;
  }

  static Future<List<int>> _derive((String, PinHash, int) input) async {
    final (pin, p, length) = input;
    final key = await Argon2id(
      parallelism: p.lanes,
      memory: p.memoryKib,
      iterations: p.iterations,
      hashLength: length,
    ).deriveKey(secretKey: SecretKey(utf8.encode(pin)), nonce: base64Decode(p.salt));
    return key.extractBytes();
  }
}
