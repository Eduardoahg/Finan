import 'dart:convert';
import 'dart:typed_data';

import '../../../core/result/result.dart';

/// The password of a backup. It is used exactly as typed and never stored.
abstract final class BackupPassword {
  static const int minLength = 10;

  static bool isValid(String password) => password.runes.length >= minLength;
}

/// An encrypted backup file: how its key was made, and the sealed backup.
///
/// A file comes from outside, so [parse] bounds everything before any of it is
/// used: the cost of the key could otherwise exhaust the memory.
class EncryptedBackup {
  const EncryptedBackup({
    required this.memoryKib,
    required this.iterations,
    required this.lanes,
    required this.salt,
    required this.nonce,
    required this.data,
  });

  static const String format = 'finan-backup-encrypted';
  static const int version = 1;
  static const int saltBytes = 16;
  static const int nonceBytes = 12;

  /// Seal that closes [data].
  static const int tagBytes = 16;

  static const String _kdf = 'argon2id';
  static const String _cipher = 'aes-256-gcm';
  static const int _maxMemoryKib = 64 * 1024;
  static const int _maxIterations = 10;
  static const int _maxLanes = 4;

  final int memoryKib;
  final int iterations;
  final int lanes;
  final Uint8List salt;
  final Uint8List nonce;

  /// Encrypted backup followed by its seal.
  final Uint8List data;

  static bool looksEncrypted(String text) => _decode(text)?['format'] == format;

  static Result<EncryptedBackup> parse(String text) {
    Err<EncryptedBackup> bad(String message) => Err(ValidationFailure({'file': message}));
    final file = _decode(text);
    if (file == null || file['format'] != format) {
      return bad('El archivo no es un respaldo cifrado de Finan');
    }
    if (file['version'] != version) return bad('Versión de respaldo no compatible');
    if (file case {
      'kdf': {
        'name': _kdf,
        'memoryKib': final int memoryKib,
        'iterations': final int iterations,
        'lanes': final int lanes,
        'salt': final String salt,
      },
      'cipher': {'name': _cipher, 'nonce': final String nonce},
      'data': final String data,
    }) {
      final saltData = _bytes(salt);
      final nonceData = _bytes(nonce);
      final sealed = _bytes(data);
      if (lanes >= 1 &&
          lanes <= _maxLanes &&
          // Argon2 needs eight blocks for each lane.
          memoryKib >= 8 * lanes &&
          memoryKib <= _maxMemoryKib &&
          iterations >= 1 &&
          iterations <= _maxIterations &&
          saltData?.length == saltBytes &&
          nonceData?.length == nonceBytes &&
          sealed != null &&
          sealed.length >= tagBytes) {
        return Ok(
          EncryptedBackup(
            memoryKib: memoryKib,
            iterations: iterations,
            lanes: lanes,
            salt: saltData!,
            nonce: nonceData!,
            data: sealed,
          ),
        );
      }
    }
    return bad('Respaldo cifrado dañado');
  }

  /// What the seal covers besides [data]. Built from the values, so the order or
  /// spacing of the file does not matter.
  List<int> get authenticatedHeader => utf8.encode(
    [
      format,
      version,
      _kdf,
      memoryKib,
      iterations,
      lanes,
      base64Encode(salt),
      _cipher,
      base64Encode(nonce),
    ].join('|'),
  );

  String toJsonText() => jsonEncode({
    'format': format,
    'version': version,
    'kdf': {
      'name': _kdf,
      'memoryKib': memoryKib,
      'iterations': iterations,
      'lanes': lanes,
      'salt': base64Encode(salt),
    },
    'cipher': {'name': _cipher, 'nonce': base64Encode(nonce)},
    'data': base64Encode(data),
  });

  static Map<String, dynamic>? _decode(String text) {
    try {
      final decoded = jsonDecode(text);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static Uint8List? _bytes(String text) {
    try {
      return base64Decode(text);
    } on FormatException {
      return null;
    }
  }
}
