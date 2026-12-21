import 'dart:typed_data';

import 'captured_notification.dart';

/// An installed app the user can pick as a notification source.
final class LaunchableApp {
  const LaunchableApp({required this.packageName, required this.label, this.iconPng});

  final String packageName;
  final String label;
  final Uint8List? iconPng;
}

/// State of the Android listener as the native side reports it.
final class CaptureStatus {
  const CaptureStatus({required this.accessGranted, required this.enabled, required this.packages});

  /// Nothing granted, nothing enabled, no apps: also the answer off Android.
  static const off = CaptureStatus(accessGranted: false, enabled: false, packages: {});

  final bool accessGranted;
  final bool enabled;
  final Set<String> packages;
}

/// Bridge to the Android notification listener. Only exists on Android.
abstract interface class NotificationCapture {
  bool get supported;
  Future<CaptureStatus> status();
  Future<void> openAccessSettings();

  /// Android's App info screen (where «Permitir ajustes restringidos» lives).
  Future<void> openAppInfo();
  Future<List<LaunchableApp>> listLaunchableApps();
  Future<void> setConfig({required bool enabled, required Set<String> packages});

  /// Entries waiting on the native side. They stay there until [ack]ed.
  /// Malformed entries are acked by the implementation and left out.
  Future<List<CapturedNotification>> drain();
  Future<void> ack(List<String> ids);
  Future<void> clear();
}
