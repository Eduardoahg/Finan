import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_recurring_repository.dart';
import 'domain/notification_scheduler.dart';
import 'domain/pending_occurrence.dart';
import 'domain/recurring_repository.dart';
import 'domain/recurring_rule.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
RecurringRepository recurringRepository(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  final counterparties = ref.watch(counterpartyRepositoryProvider);
  return DriftRecurringRepository(
    db,
    clock,
    ids,
    DriftTransactionRepository(db, clock, ids, counterparties),
    counterparties,
  );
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
