import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../providers.dart';

/// Asks for the OS notification permission once, after the first rule is
/// saved. A denial is silent: the in-app channel keeps working. No-op where
/// there is no system scheduler (Web, tests).
Future<void> requestNotificationPermissionOnce(WidgetRef ref) async {
  final plugin = ref.read(systemNotificationPluginProvider);
  if (plugin == null) return;
  try {
    final store = ref.read(notificationPermissionStoreProvider);
    if (await store.wasAsked()) return;
    await store.markAsked();
    await plugin.requestPermission();
  } on Object catch (e, s) {
    AppLogger.error('Notification permission request failed', e, s);
  }
}
