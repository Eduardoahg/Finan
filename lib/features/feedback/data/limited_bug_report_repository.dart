import '../../../core/result/result.dart';
import '../domain/bug_report.dart';

/// Most reports one device may send in [kBugReportWindow].
const int kBugReportsPerDay = 5;

/// Rolling window for [kBugReportsPerDay].
const Duration kBugReportWindow = Duration(hours: 24);

/// Limits [inner] to [kBugReportsPerDay] successful reports per rolling 24
/// hours on this device. It counts locally, so reports stay anonymous; it
/// stops a person from sending too many, not a script that calls the server.
class LimitedBugReportRepository implements BugReportRepository {
  LimitedBugReportRepository({
    required this._inner,
    required this._readSent,
    required this._writeSent,
    required this._nowUtcMs,
  });

  final BugReportRepository _inner;
  final Future<List<int>> Function() _readSent;
  final Future<void> Function(List<int> sentUtcMs) _writeSent;
  final int Function() _nowUtcMs;

  @override
  Future<Result<void>> submit(BugReportDraft draft) async {
    final now = _nowUtcMs();
    final since = now - kBugReportWindow.inMilliseconds;
    final List<int> recent;
    try {
      // A time in the future (the clock was moved back) still counts.
      recent = [for (final t in await _readSent()) if (t > since) t];
    } on Object {
      return const Err(StorageFailure());
    }
    if (recent.length >= kBugReportsPerDay) {
      return const Err(
        RateLimitFailure('Ya enviaste $kBugReportsPerDay reportes hoy. Puedes enviar otro mañana'),
      );
    }
    final result = await _inner.submit(draft);
    if (result.isOk) {
      try {
        await _writeSent([...recent, now]);
      } on Object {
        // The report was sent; losing one count only loosens the limit.
      }
    }
    return result;
  }
}
