import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/logging/app_logger.dart';
import '../../../core/notifications/fnv1a.dart';
import '../domain/notification_scheduler.dart';

/// Thin seam over the OS notification plugin so [LocalNotificationScheduler]
/// can be tested with a fake.
abstract interface class NotificationPlugin {
  Future<void> initialize();

  /// Pending requests: id -> payload.
  Future<Map<int, String?>> pendingPayloads();

  Future<void> cancel(int id);

  Future<void> cancelAll();

  /// True when pending requests are listed with their payload and scheduling
  /// an id replaces the previous one (Android). When false (Windows), the
  /// scheduler cancels everything and schedules the full list on each sync.
  bool get diffable;

  /// Whether the OS lets Finan fire at the exact time. False when Android
  /// needs a permission the user has not granted.
  Future<bool> canScheduleExact();

  /// Without [exact], Android may delay the notice up to an hour.
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String payload,
    required bool exact,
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

  /// `<epoch ms>|<hash of title+body>`, plus `|exact`: detects time, content
  /// and precision changes without storing the content itself.
  static String _payload(ScheduledNotice n, {required bool exact}) =>
      '${n.at.millisecondsSinceEpoch}|${_digest('${n.title}\u0000${n.body}')}'
      '${exact ? '|exact' : ''}';

  /// Asked on every sync: the user can grant or revoke it at any time.
  Future<bool> _canScheduleExact() async {
    try {
      return await _plugin.canScheduleExact();
    } on Object catch (e, s) {
      AppLogger.error('Exact alarm check failed', e, s);
      return false;
    }
  }

  static String _digest(String text) => fnv1a32(text).toRadixString(16);

  Future<void> _schedule(ScheduledNotice n, {required bool exact}) async {
    if (!n.at.isAfter(_now())) return;
    try {
      await _plugin.schedule(
        id: n.id,
        at: n.at,
        title: n.title,
        body: n.body,
        payload: _payload(n, exact: exact),
        exact: exact,
      );
    } on Object catch (e, s) {
      AppLogger.error('Notification schedule failed', e, s);
    }
  }

  /// Tail of the sync queue: syncs run one at a time, in call order, so a
  /// cancelAll never interleaves with another sync's schedules.
  Future<void> _queue = Future<void>.value();

  @override
  Future<void> sync(List<ScheduledNotice> notices) {
    final run = _queue.then((_) => _syncNow(notices));
    _queue = run;
    return run;
  }

  Future<void> _syncNow(List<ScheduledNotice> notices) async {
    try {
      if (!await (_ready ??= _init())) return;
      final exact = await _canScheduleExact();
      if (!_plugin.diffable) {
        await _plugin.cancelAll();
        for (final n in notices) {
          await _schedule(n, exact: exact);
        }
        return;
      }
      final pending = await _plugin.pendingPayloads();
      final wanted = {for (final n in notices) n.id};
      for (final id in pending.keys) {
        if (!wanted.contains(id)) await _plugin.cancel(id);
      }
      final now = _now();
      for (final n in notices) {
        if (!n.at.isAfter(now)) continue;
        if (pending.containsKey(n.id)) {
          if (pending[n.id] == _payload(n, exact: exact)) continue;
          await _plugin.cancel(n.id);
        }
        await _schedule(n, exact: exact);
      }
    } on Object catch (e, s) {
      AppLogger.error('Notification sync failed', e, s);
    }
  }
}

/// [NotificationPlugin] backed by `flutter_local_notifications` (Android and
/// Windows). Android uses exact alarms when the user allows them, inexact
/// ones otherwise.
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
    tz.setLocalLocation(await _localLocation());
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

  /// Device zone, or UTC when the OS reports a zone the database lacks.
  static Future<tz.Location> _localLocation() async {
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      return tz.getLocation(zone.identifier);
    } on Object catch (e, s) {
      AppLogger.error('Time zone lookup failed, using UTC', e, s);
      return tz.UTC;
    }
  }

  @override
  Future<Map<int, String?>> pendingPayloads() async => {
    for (final p in await _plugin.pendingNotificationRequests()) p.id: p.payload,
  };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  // Windows lists pending toasts without payload and does not replace by id.
  @override
  bool get diffable => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String payload,
    required bool exact,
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
    androidScheduleMode: exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle,
    title: title,
    body: body,
    payload: payload,
  );

  /// False when the user or the system blocks Finan's notifications. Android
  /// only: true elsewhere.
  Future<bool> areEnabled() async => await _android?.areNotificationsEnabled() ?? true;

  @override
  Future<bool> canScheduleExact() async => await _android?.canScheduleExactNotifications() ?? true;

  /// Opens the system page where the user allows exact alarms. Android only.
  Future<void> requestExact() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } on Object catch (e, s) {
      AppLogger.error('Exact alarm request failed', e, s);
    }
  }

  /// Opens Finan's notification settings of the system. Android only.
  Future<void> openSettings() async {
    try {
      await _android?.openAppNotificationSettings();
    } on Object catch (e, s) {
      AppLogger.error('Opening the notification settings failed', e, s);
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asks the OS for notification permission. Android only; Windows needs none.
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? true;
}
