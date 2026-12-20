import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
// The only way to translate the system dialog. It is the Android half of
// `local_auth`, always installed with it.
// ignore: depend_on_referenced_packages
import 'package:local_auth_android/local_auth_android.dart' show AndroidAuthMessages;

import '../../../core/logging/app_logger.dart';
import '../domain/biometric_auth.dart';

/// Biometrics on Android only. The phone's own PIN is never accepted.
class LocalBiometricAuth implements BiometricAuth {
  LocalBiometricAuth([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> available() async {
    if (!_supported) return false;
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> authenticate({
    required String title,
    required String reason,
    required String cancelLabel,
  }) async {
    if (!_supported) return false;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        authMessages: [
          AndroidAuthMessages(signInTitle: title, signInHint: '', cancelButton: cancelLabel),
        ],
      );
    } on Object {
      // Cancelled, locked out or not available: the PIN is always there.
      AppLogger.info('biometric unlock not completed');
      return false;
    }
  }
}
