import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Opens the system dialog for the fingerprint or face. Android keeps the app
/// in view under it, so it does not count as leaving.
Future<bool> askBiometrics(BuildContext context, WidgetRef ref) {
  final l10n = context.l10n;
  return ref
      .read(biometricAuthProvider)
      .authenticate(
        title: l10n.lockBiometricsTitle,
        reason: l10n.lockBiometricsReason,
        cancelLabel: l10n.lockBiometricsCancel,
      );
}
