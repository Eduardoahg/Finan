import 'dart:async' show unawaited;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/logging/app_logger.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../accounts/providers.dart';
import '../auth/domain/auth_state.dart';
import '../auth/providers.dart';
import '../settings/providers.dart';
import '../sync/domain/setup_outcome.dart';
import '../sync/providers.dart';
import '../transactions/providers.dart';
import 'data/drift_inbox_repository.dart';
import 'data/image_text_reader_channel.dart';
import 'data/notification_capture_channel.dart';
import 'data/share_inbox_channel.dart';
import 'data/unsupported_image_text_reader.dart';
import 'data/unsupported_share_inbox.dart';
import 'domain/image_text_reader.dart';
import 'domain/inbox_repository.dart';
import 'domain/notification_capture.dart';
import 'domain/notification_ingestor.dart';
import 'domain/pending_item.dart';
import 'domain/share_inbox.dart';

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

@Riverpod(keepAlive: true)
ImageTextReader imageTextReader(Ref ref) {
  final channel = MethodChannelImageTextReader();
  return channel.supported ? channel : UnsupportedImageTextReader();
}

@Riverpod(keepAlive: true)
ShareInbox shareInbox(Ref ref) {
  final channel = MethodChannelShareInbox();
  return channel.supported ? channel : UnsupportedShareInbox();
}

@riverpod
NotificationIngestor notificationIngestor(Ref ref) => NotificationIngestor(
  ref.watch(notificationCaptureProvider),
  ref.watch(inboxRepositoryProvider),
);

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

/// Turns capture off and empties the native queue as soon as a session ends
/// (sign-out, deleted account, refused session) or changes owner, and at start
/// when nobody is signed in. The switch, the chosen apps and the queue are
/// device-wide: left alone they would keep collecting bank text nobody can see
/// and hand it to the next account. Does nothing when cloud is off or capture
/// is unsupported.
@Riverpod(keepAlive: true)
void notificationSessionEnd(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return;
  String? owner;
  ref.listen(authStateProvider, (_, next) {
    final state = next.value;
    if (state == null) return; // Not known yet.
    final userId = state is AuthSignedIn ? state.userId : null;
    final previous = owner;
    owner = userId;
    if (userId != null && (previous == null || previous == userId)) return;
    final capture = ref.read(notificationCaptureProvider);
    if (!capture.supported) return;
    unawaited(_stopCapture(capture));
  }, fireImmediately: true);
}

/// Forgets what was shared to Finan and not yet opened when a session ends or
/// changes owner (and at start when nobody is signed in), so another account
/// never sees it. Does nothing when cloud is off or sharing is unsupported.
@Riverpod(keepAlive: true)
void shareSessionEnd(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return;
  String? owner;
  ref.listen(authStateProvider, (_, next) {
    final state = next.value;
    if (state == null) return; // Not known yet.
    final userId = state is AuthSignedIn ? state.userId : null;
    final previous = owner;
    owner = userId;
    if (userId != null && (previous == null || previous == userId)) return;
    final share = ref.read(shareInboxProvider);
    if (!share.supported) return;
    unawaited(share.clear());
  }, fireImmediately: true);
}

Future<void> _stopCapture(NotificationCapture capture) async {
  try {
    await capture.setConfig(enabled: false, packages: const {});
    await capture.clear();
  } on Object catch (e, st) {
    AppLogger.error('stopping notification capture failed', e, st);
  }
}
