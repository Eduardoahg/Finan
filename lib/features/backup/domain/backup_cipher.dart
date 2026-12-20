import '../../../core/result/result.dart';

/// Turns a backup into a file that only opens with its password.
abstract interface class BackupCipher {
  Future<String> encrypt(String backup, String password);

  /// The backup inside [file]. Fails the same way for a wrong password and for a
  /// damaged file: they cannot be told apart.
  Future<Result<String>> decrypt(String file, String password);
}
