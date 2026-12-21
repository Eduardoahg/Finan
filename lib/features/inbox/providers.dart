import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../accounts/providers.dart';
import '../auth/providers.dart';
import '../settings/providers.dart';
import '../sync/domain/setup_outcome.dart';
import '../sync/providers.dart';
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

/// True while the local database can be opened: always with cloud off, and
/// with cloud on once a session exists and its account database is prepared.
/// Does not wait for the first cloud pull: draining only writes locally.
@riverpod
bool notificationDrainReady(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return true;
  final userId = ref.watch(sessionUserIdProvider);
  if (userId == null) return false;
  return ref.watch(accountSetupProvider(userId)).value is SetupReady;
}
