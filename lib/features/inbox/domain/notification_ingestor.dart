import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import 'inbox_repository.dart';
import 'notification_capture.dart';

/// Moves captured notifications from the native queue into the review inbox.
///
/// The native side keeps an entry until it is acked, and the inbox dedupes by
/// notification identity, so a crash between saving and acking only replays
/// the entry: it is skipped the second time.
class NotificationIngestor {
  NotificationIngestor(this._capture, this._inbox);

  final NotificationCapture _capture;
  final InboxRepository _inbox;

  /// Number of entries stored or skipped; acks only what the inbox accepted.
  Future<int> run() async {
    if (!_capture.supported) return 0;
    final entries = await _capture.drain();
    if (entries.isEmpty) return 0;
    final done = <String>[];
    for (final entry in entries) {
      final result = await _inbox.addFromNotification(entry);
      if (result is Ok) {
        done.add(entry.id);
      } else {
        AppLogger.warning('notification not stored; kept for the next run');
      }
    }
    if (done.isNotEmpty) await _capture.ack(done);
    return done.length;
  }
}
