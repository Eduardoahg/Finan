import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../accounts/providers.dart';
import '../settings/providers.dart';
import '../transactions/providers.dart';
import 'data/drift_inbox_repository.dart';
import 'data/notification_capture_channel.dart';
import 'domain/inbox_repository.dart';
import 'domain/notification_capture.dart';
import 'domain/notification_ingestor.dart';
import 'domain/pending_item.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
InboxRepository inboxRepository(Ref ref) => DriftInboxRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
  ref.watch(transactionRepositoryProvider),
  ref.watch(accountRepositoryProvider),
  ref.watch(settingsRepositoryProvider),
);

@riverpod
Stream<List<PendingItem>> pendingItems(Ref ref) =>
    ref.watch(inboxRepositoryProvider).watchPending();

@riverpod
Stream<int> pendingCount(Ref ref) => ref.watch(inboxRepositoryProvider).watchPendingCount();

@Riverpod(keepAlive: true)
NotificationCapture notificationCapture(Ref ref) => MethodChannelNotificationCapture();

@riverpod
NotificationIngestor notificationIngestor(Ref ref) =>
    NotificationIngestor(ref.watch(notificationCaptureProvider), ref.watch(inboxRepositoryProvider));
