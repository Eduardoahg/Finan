import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/logging/app_logger.dart';
import '../domain/captured_notification.dart';
import '../domain/notification_capture.dart';

/// [NotificationCapture] over the `finan/notifications` method channel.
///
/// Every call is a no-op with a safe default off Android or when the native
/// side fails. Failures are logged without any payload.
class MethodChannelNotificationCapture implements NotificationCapture {
  MethodChannelNotificationCapture({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('finan/notifications');

  final MethodChannel _channel;

  @override
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<T?> _call<T>(String method, [Object? args]) async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on Object catch (e) {
      AppLogger.warning('notification channel call failed ($method, ${e.runtimeType})');
      return null;
    }
  }

  @override
  Future<CaptureStatus> status() async {
    final raw = await _call<Map<Object?, Object?>>('status');
    if (raw == null) return CaptureStatus.off;
    final packages = raw['packages'];
    return CaptureStatus(
      accessGranted: raw['accessGranted'] == true,
      enabled: raw['enabled'] == true,
      packages: packages is List ? packages.whereType<String>().toSet() : const {},
    );
  }

  @override
  Future<void> openAccessSettings() => _call<void>('openAccessSettings');

  @override
  Future<void> openAppInfo() => _call<void>('openAppInfo');

  @override
  Future<List<LaunchableApp>> listLaunchableApps() async {
    final raw = await _call<List<Object?>>('listLaunchableApps');
    if (raw == null) return const [];
    final apps = <LaunchableApp>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final package = entry['packageName'];
      final label = entry['label'];
      final icon = entry['iconPng'];
      if (package is! String || label is! String) continue;
      apps.add(
        LaunchableApp(packageName: package, label: label, iconPng: icon is Uint8List ? icon : null),
      );
    }
    return apps;
  }

  @override
  Future<void> setConfig({required bool enabled, required Set<String> packages}) =>
      _call<void>('setConfig', {'enabled': enabled, 'packages': packages.toList()});

  @override
  Future<List<CapturedNotification>> drain() async {
    final raw = await _call<List<Object?>>('drain');
    if (raw == null) return const [];
    final good = <CapturedNotification>[];
    final bad = <String>[];
    for (final entry in raw) {
      final parsed = entry is Map ? CapturedNotification.fromMap(entry) : null;
      if (parsed != null) {
        good.add(parsed);
      } else if (entry is Map && entry['id'] is String) {
        bad.add(entry['id'] as String);
      }
    }
    if (bad.isNotEmpty) await ack(bad);
    return good;
  }

  @override
  Future<void> ack(List<String> ids) async {
    if (ids.isEmpty) return;
    await _call<void>('ack', ids);
  }

  @override
  Future<void> clear() => _call<void>('clear');
}
