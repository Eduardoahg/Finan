import 'dart:async' show unawaited;
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/money/money_formatter.dart';
import '../../core/notifications/notice_hub.dart';
import '../../core/privacy/privacy_mode.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../../l10n/app_localizations.dart';
import '../app_lock/providers.dart';
import '../auth/domain/auth_state.dart';
import '../auth/providers.dart';
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_recurring_repository.dart';
import 'data/local_notification_scheduler.dart';
import 'data/notification_permission_store.dart';
import 'domain/notice_access.dart';
import 'domain/notice_environment.dart';
import 'domain/notification_scheduler.dart';
import 'domain/pending_occurrence.dart';
import 'domain/recurring_repository.dart';
import 'domain/recurring_rule.dart';
import 'presentation/notice_texts_l10n.dart';

part 'providers.g.dart';

/// Notices show on the lock screen of the device: no amounts there while they
/// are hidden or Finan asks for a PIN.
@Riverpod(keepAlive: true)
bool hideNoticeAmounts(Ref ref) =>
    ref.watch(privacyModeProvider) || ref.watch(appLockProvider).enabled;

@Riverpod(keepAlive: true)
RecurringRepository recurringRepository(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  final counterparties = ref.watch(counterpartyRepositoryProvider);
  final repo = DriftRecurringRepository(
    db,
    clock,
    ids,
    DriftTransactionRepository(db, clock, ids, counterparties),
    counterparties,
    noticeHub: ref.watch(noticeHubProvider),
    // Read lazily so privacy mode is current at each sync.
    noticeEnvironment: () => NoticeEnvironment(
      privacyMode: ref.read(hideNoticeAmountsProvider),
      texts: L10nNoticeTexts(lookupAppLocalizations(const Locale('es'))),
      formatter: const MoneyFormatter(),
    ),
  );
  // Notices already scheduled may carry amounts; rebuild when privacy flips.
  ref.listen(hideNoticeAmountsProvider, (_, _) => repo.syncNotices());
  return repo;
}

/// OS notification plugin. Null by default (tests, Web, Linux, macOS);
/// `bootstrap` overrides it with [createSystemNotificationPlugin] on Android
/// and Windows.
@Riverpod(keepAlive: true)
FlutterNotificationPlugin? systemNotificationPlugin(Ref ref) => null;

/// The real plugin on Android and Windows (not Web); null elsewhere.
FlutterNotificationPlugin? createSystemNotificationPlugin() {
  if (kIsWeb) return null;
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.windows) {
    return null;
  }
  final l10n = lookupAppLocalizations(const Locale('es'));
  return FlutterNotificationPlugin(
    channelName: l10n.notificationChannelName,
    channelDescription: l10n.notificationChannelDescription,
  );
}

/// What the system lets Finan's notices do on this device. Punctual where
/// there are no system notices (Web): there is nothing to fix.
@riverpod
Future<NoticeAccess> noticeAccess(Ref ref) async {
  final plugin = ref.watch(systemNotificationPluginProvider);
  if (plugin == null) return NoticeAccess.punctual;
  if (!await plugin.areEnabled()) return NoticeAccess.blocked;
  return await plugin.canScheduleExact() ? NoticeAccess.punctual : NoticeAccess.late;
}

/// True once the user chose to live with late notices on this device.
@riverpod
Future<bool> lateNoticesAccepted(Ref ref) =>
    ref.watch(notificationPermissionStoreProvider).lateAccepted();

@Riverpod(keepAlive: true)
NotificationPermissionStore notificationPermissionStore(Ref ref) =>
    NotificationPermissionStore(ref.watch(appDatabaseProvider));

/// The only path to the OS scheduler: merges recurring, loan, card and
/// savings notices. One per session (see [noticeSessionEnd]).
@Riverpod(keepAlive: true)
NoticeHub noticeHub(Ref ref) {
  ref.watch(sessionUserIdProvider);
  final hub = NoticeHub(ref.watch(notificationSchedulerProvider));
  ref.onDispose(hub.retire);
  return hub;
}

/// Cancels the OS notices of an account as soon as its session ends
/// (sign-out, deleted account, refused session), and at start when nobody is
/// signed in: they name its loans, cards and rules, and would keep firing for
/// whoever uses the device next. The next account schedules its own when
/// `RecurringRunner` runs. Does nothing when cloud is off.
@Riverpod(keepAlive: true)
void noticeSessionEnd(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return;
  String? owner;
  ref.listen(authStateProvider, (_, next) {
    final state = next.value;
    if (state == null) return; // Not known yet.
    final userId = state is AuthSignedIn ? state.userId : null;
    final previous = owner;
    owner = userId;
    if (userId != null && (previous == null || previous == userId)) return;
    // Already the hub of the new session: reading it retired the old one.
    final hub = ref.read(noticeHubProvider);
    unawaited(hub.clear());
    if (userId == null) hub.retire();
  }, fireImmediately: true);
}

@Riverpod(keepAlive: true)
NotificationScheduler notificationScheduler(Ref ref) {
  final plugin = ref.watch(systemNotificationPluginProvider);
  return plugin == null ? const NoopNotificationScheduler() : LocalNotificationScheduler(plugin);
}

@riverpod
Stream<List<RecurringRule>> recurringRules(Ref ref) =>
    ref.watch(recurringRepositoryProvider).watchRules();

@riverpod
Stream<List<PendingOccurrence>> pendingOccurrences(Ref ref) =>
    ref.watch(recurringRepositoryProvider).watchPending();

@riverpod
Stream<List<PendingOccurrence>> autoSkipped(Ref ref) =>
    ref.watch(recurringRepositoryProvider).watchAutoSkipped();
