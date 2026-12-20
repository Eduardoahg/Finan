import 'dart:convert';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/backup/domain/encrypted_backup.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _file() => {
  'format': 'finan-backup-encrypted',
  'version': 1,
  'kdf': {
    'name': 'argon2id',
    'memoryKib': 19456,
    'iterations': 2,
    'lanes': 1,
    'salt': base64Encode(List.filled(16, 1)),
  },
  'cipher': {'name': 'aes-256-gcm', 'nonce': base64Encode(List.filled(12, 2))},
  'data': base64Encode(List.filled(40, 3)),
};

Map<String, Object?> _with(String section, String key, Object? value) {
  final file = _file();
  file[section] = {...file[section]! as Map<String, Object?>, key: value};
  return file;
}

void main() {
  test('tells an encrypted backup from any other file', () {
    expect(EncryptedBackup.looksEncrypted(jsonEncode(_file())), isTrue);
    expect(EncryptedBackup.looksEncrypted('{"format":"finan-backup","tables":{}}'), isFalse);
    expect(EncryptedBackup.looksEncrypted('no es json'), isFalse);
    expect(EncryptedBackup.looksEncrypted('[]'), isFalse);
  });

  test('reads its own text back', () {
    final parsed = EncryptedBackup.parse(jsonEncode(_file())).valueOrNull!;
    final again = EncryptedBackup.parse(parsed.toJsonText()).valueOrNull!;
    expect(again.authenticatedHeader, parsed.authenticatedHeader);
    expect(again.data, parsed.data);
  });

  final rejected = <String, Map<String, Object?>>{
    'another version': {..._file(), 'version': 2},
    'another key function': _with('kdf', 'name', 'pbkdf2'),
    'too much memory': _with('kdf', 'memoryKib', 65537),
    'too little memory': _with('kdf', 'memoryKib', 7),
    'too many iterations': _with('kdf', 'iterations', 11),
    'no iterations': _with('kdf', 'iterations', 0),
    'too many lanes': _with('kdf', 'lanes', 5),
    'a short salt': _with('kdf', 'salt', base64Encode(List.filled(8, 1))),
    'a salt that is not base64': _with('kdf', 'salt', '***'),
    'another cipher': _with('cipher', 'name', 'aes-128-cbc'),
    'a long nonce': _with('cipher', 'nonce', base64Encode(List.filled(16, 1))),
    'missing key data': {..._file(), 'kdf': null},
    'data shorter than its seal': {..._file(), 'data': base64Encode(List.filled(15, 1))},
    'data that is not text': {..._file(), 'data': 5},
  };
  for (final MapEntry(key: name, value: file) in rejected.entries) {
    test('rejects $name', () {
      expect(EncryptedBackup.parse(jsonEncode(file)), isA<Err<EncryptedBackup>>());
    });
  }

  test('a password needs ten characters, counted as the person sees them', () {
    expect(BackupPassword.isValid('123456789'), isFalse);
    expect(BackupPassword.isValid('1234567890'), isTrue);
    expect(BackupPassword.isValid('😀😀😀😀😀'), isFalse);
  });
}
