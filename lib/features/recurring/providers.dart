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
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_recurring_repository.dart';
import 'data/local_notification_scheduler.dart';
import 'data/notification_permission_store.dart';
import 'domain/notice_environment.dart';
import 'domain/notification_scheduler.dart';
import 'domain/pending_occurrence.dart';
import 'domain/recurring_repository.dart';
import 'domain/recurring_rule.dart';
import 'presentation/notice_texts_l10n.dart';

part 'providers.g.dart';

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
      privacyMode: ref.read(privacyModeProvider),
      texts: L10nNoticeTexts(lookupAppLocalizations(const Locale('es'))),
      formatter: const MoneyFormatter(),
    ),
  );
  // Notices already scheduled may carry amounts; rebuild when privacy flips.
  ref.listen(privacyModeProvider, (_, _) => repo.syncNotices());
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

@Riverpod(keepAlive: true)
NotificationPermissionStore notificationPermissionStore(Ref ref) =>
    NotificationPermissionStore(ref.watch(appDatabaseProvider));

/// The only path to the OS scheduler: merges recurring, loan, card and
/// savings notices.
@Riverpod(keepAlive: true)
NoticeHub noticeHub(Ref ref) => NoticeHub(ref.watch(notificationSchedulerProvider));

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
