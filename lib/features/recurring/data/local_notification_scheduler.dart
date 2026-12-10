import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/logging/app_logger.dart';
import '../domain/notification_scheduler.dart';

/// Thin seam over the OS notification plugin so [LocalNotificationScheduler]
/// can be tested with a fake.
abstract interface class NotificationPlugin {
  Future<void> initialize();

  /// Pending requests: id -> payload.
  Future<Map<int, String?>> pendingPayloads();

  Future<void> cancel(int id);

  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String payload,
  });
}

/// Schedules [ScheduledNotice]s as OS notifications. Initializes lazily on the
/// first [sync]; [sync] never throws.
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler(this._plugin, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final NotificationPlugin _plugin;
  final DateTime Function() _now;
  Future<bool>? _ready;

  Future<bool> _init() async {
    try {
      await _plugin.initialize();
      return true;
    } on Object catch (e, s) {
      AppLogger.error('Notification init failed', e, s);
      return false;
    }
  }

  @override
  Future<void> sync(List<ScheduledNotice> notices) async {
    try {
      if (!await (_ready ??= _init())) return;
      final pending = await _plugin.pendingPayloads();
      final wanted = {for (final n in notices) n.id};
      for (final id in pending.keys) {
        if (!wanted.contains(id)) await _plugin.cancel(id);
      }
      final now = _now();
      for (final n in notices) {
        if (!n.at.isAfter(now)) continue;
        final payload = '${n.at.millisecondsSinceEpoch}';
        if (pending.containsKey(n.id) && pending[n.id] == payload) continue;
        try {
          await _plugin.schedule(
            id: n.id,
            at: n.at,
            title: n.title,
            body: n.body,
            payload: payload,
          );
        } on Object catch (e, s) {
          AppLogger.error('Notification schedule failed', e, s);
        }
      }
    } on Object catch (e, s) {
      AppLogger.error('Notification sync failed', e, s);
    }
  }
}

/// [NotificationPlugin] backed by `flutter_local_notifications` (Android and
/// Windows). Android uses inexact alarms only.
class FlutterNotificationPlugin implements NotificationPlugin {
  FlutterNotificationPlugin({required this.channelName, required this.channelDescription});

  static const channelId = 'recurring_reminders';
  static const _windowsAppId = 'com.finanapp.finan_app';
  static const _windowsGuid = '7c1b6f0e-5a52-4d0b-9a38-2f6c8e41b7d3';

  final String channelName;
  final String channelDescription;
  final _plugin = FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        windows: WindowsInitializationSettings(
          appName: 'Finan',
          appUserModelId: _windowsAppId,
          guid: _windowsGuid,
        ),
      ),
    );
  }

  @override
  Future<Map<int, String?>> pendingPayloads() async => {
    for (final p in await _plugin.pendingNotificationRequests()) p.id: p.payload,
  };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String payload,
  }) => _plugin.zonedSchedule(
    id: id,
    scheduledDate: tz.TZDateTime.from(at, tz.local),
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        visibility: NotificationVisibility.private,
      ),
      windows: const WindowsNotificationDetails(),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    title: title,
    body: body,
    payload: payload,
  );

  /// Asks the OS for notification permission. Android only; Windows needs none.
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }
}
