import 'dart:ui' show Locale;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/money/money_formatter.dart';
import '../../core/privacy/privacy_mode.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../../l10n/app_localizations.dart';
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_recurring_repository.dart';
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
    scheduler: ref.watch(notificationSchedulerProvider),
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

@Riverpod(keepAlive: true)
NotificationScheduler notificationScheduler(Ref ref) => const NoopNotificationScheduler();

@riverpod
Stream<List<RecurringRule>> recurringRules(Ref ref) =>
    ref.watch(recurringRepositoryProvider).watchRules();

@riverpod
Stream<List<PendingOccurrence>> pendingOccurrences(Ref ref) =>
    ref.watch(recurringRepositoryProvider).watchPending();

@riverpod
Stream<List<PendingOccurrence>> autoSkipped(Ref ref) =>
    ref.watch(recurringRepositoryProvider).watchAutoSkipped();
