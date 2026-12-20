import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Opens the system dialog for the fingerprint or face.
Future<bool> askBiometrics(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final lock = ref.read(appLockProvider.notifier)..biometricPromptOpen = true;
  try {
    return await ref
        .read(biometricAuthProvider)
        .authenticate(
          title: l10n.lockBiometricsTitle,
          reason: l10n.lockBiometricsReason,
          cancelLabel: l10n.lockBiometricsCancel,
        );
  } finally {
    lock.biometricPromptOpen = false;
  }
}
