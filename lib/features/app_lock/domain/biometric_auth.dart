/// Fingerprint or face of the device. No method throws.
abstract interface class BiometricAuth {
  /// Whether the device can ask for it now (Android with one enrolled).
  Future<bool> available();

  /// Asks with [reason]; [cancelLabel] closes the system dialog.
  Future<bool> authenticate({
    required String title,
    required String reason,
    required String cancelLabel,
  });
}
