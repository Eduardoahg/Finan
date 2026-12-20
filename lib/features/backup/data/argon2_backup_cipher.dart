import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import '../../../core/result/result.dart';
import '../domain/backup_cipher.dart';
import '../domain/encrypted_backup.dart';

/// AES-256-GCM with an Argon2id key, outside the UI isolate (on Web there is
/// only one).
class Argon2BackupCipher implements BackupCipher {
  const Argon2BackupCipher({this.memoryKib = 19456, this.iterations = 2});

  final int memoryKib;
  final int iterations;

  @override
  Future<String> encrypt(String backup, String password) {
    final random = Random.secure();
    Uint8List fresh(int length) =>
        Uint8List.fromList([for (var i = 0; i < length; i++) random.nextInt(256)]);
    final header = EncryptedBackup(
      memoryKib: memoryKib,
      iterations: iterations,
      lanes: 1,
      salt: fresh(EncryptedBackup.saltBytes),
      nonce: fresh(EncryptedBackup.nonceBytes),
      data: Uint8List(0),
    );
    return compute(_seal, (header, backup, password));
  }

  @override
  Future<Result<String>> decrypt(String file, String password) async {
    switch (EncryptedBackup.parse(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        String? backup;
        try {
          backup = await compute(_open, (value, password));
        } on Object {
          // Whatever breaks while opening, the file cannot be used: the dialog
          // must not stay busy.
          backup = null;
        }
        return backup == null
            ? const Err(ValidationFailure({'password': 'Contraseña incorrecta o archivo dañado'}))
            : Ok(backup);
    }
  }

  static Future<SecretKey> _key(EncryptedBackup b, String password) => Argon2id(
    parallelism: b.lanes,
    memory: b.memoryKib,
    iterations: b.iterations,
    hashLength: 32,
  ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: b.salt);

  static Future<String> _seal((EncryptedBackup, String, String) input) async {
    final (header, backup, password) = input;
    final box = await AesGcm.with256bits().encrypt(
      utf8.encode(backup),
      secretKey: await _key(header, password),
      nonce: header.nonce,
      aad: header.authenticatedHeader,
    );
    return EncryptedBackup(
      memoryKib: header.memoryKib,
      iterations: header.iterations,
      lanes: header.lanes,
      salt: header.salt,
      nonce: header.nonce,
      data: Uint8List.fromList([...box.cipherText, ...box.mac.bytes]),
    ).toJsonText();
  }

  static Future<String?> _open((EncryptedBackup, String) input) async {
    final (b, password) = input;
    final end = b.data.length - EncryptedBackup.tagBytes;
    try {
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(
          Uint8List.sublistView(b.data, 0, end),
          nonce: b.nonce,
          mac: Mac(Uint8List.sublistView(b.data, end)),
        ),
        secretKey: await _key(b, password),
        aad: b.authenticatedHeader,
      );
      return utf8.decode(clear);
    } on SecretBoxAuthenticationError {
      return null;
    } on FormatException {
      return null;
    }
  }
}
