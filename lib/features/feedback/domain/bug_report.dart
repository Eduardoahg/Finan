import '../../../core/result/result.dart';

/// What the person is reporting. The names are stored on the server.
enum BugReportKind { bug, idea, other }

/// The platform the report comes from. The names are stored on the server.
enum ReportPlatform { android, windows, web }

/// Shortest and longest message the server accepts, after trimming.
const int kBugReportMinChars = 10;
const int kBugReportMaxChars = 2000;

/// Field key used in [ValidationFailure.fieldErrors].
const String kBugReportMessageField = 'message';

/// A report as the person wrote it. It carries nothing that identifies them.
class BugReportDraft {
  const BugReportDraft({required this.kind, required this.message});

  final BugReportKind kind;
  final String message;
}

/// Checks [message] the same way the server does. Returns the trimmed text, or
/// a [ValidationFailure] for [kBugReportMessageField].
Result<String> validateBugReportMessage(String message) {
  final trimmed = message.trim();
  if (trimmed.length < kBugReportMinChars) {
    return const Err(
      ValidationFailure({kBugReportMessageField: 'Escribe al menos $kBugReportMinChars caracteres'}),
    );
  }
  if (trimmed.length > kBugReportMaxChars) {
    return const Err(
      ValidationFailure({kBugReportMessageField: 'Máximo $kBugReportMaxChars caracteres'}),
    );
  }
  return Ok(trimmed);
}

/// Sends anonymous problem reports.
abstract interface class BugReportRepository {
  /// Validates and sends [draft]. Fails with [ValidationFailure],
  /// [NetworkFailure], [RateLimitFailure] or [StorageFailure].
  Future<Result<void>> submit(BugReportDraft draft);
}
