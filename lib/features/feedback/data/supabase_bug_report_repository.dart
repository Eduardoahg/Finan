import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/bug_report.dart';

/// Calls a server function with named parameters. Throws on failure.
typedef RpcCall = Future<void> Function(String function, Map<String, Object> params);

/// Sends reports through the `submit_bug_report` server function. It sends
/// only the kind, the trimmed message, [appVersion] and [platform].
class SupabaseBugReportRepository implements BugReportRepository {
  SupabaseBugReportRepository({
    required this._rpc,
    required this.appVersion,
    required this.platform,
    this.timeout = const Duration(seconds: 15),
  });

  final RpcCall _rpc;
  final String appVersion;
  final ReportPlatform platform;
  final Duration timeout;

  @override
  Future<Result<void>> submit(BugReportDraft draft) async {
    final validated = validateBugReportMessage(draft.message);
    final String message;
    switch (validated) {
      case Ok(:final value):
        message = value;
      case Err(:final failure):
        return Err(failure);
    }
    try {
      await _rpc('submit_bug_report', {
        'p_kind': draft.kind.name,
        'p_message': message,
        'p_app_version': appVersion,
        'p_platform': platform.name,
      }).timeout(timeout);
      return const Ok(null);
    } on PostgrestException catch (e) {
      if (e.code == 'P0001' && e.message.contains('bug_report_rate_limited')) {
        return const Err(RateLimitFailure());
      }
      if (e.code == '23514') {
        return const Err(
          ValidationFailure({kBugReportMessageField: 'El servidor no aceptó el reporte'}),
        );
      }
      AppLogger.warning('Bug report rejected (${e.code})');
      return const Err(StorageFailure('No se pudo enviar el reporte. Inténtalo de nuevo'));
    } on Object catch (e) {
      AppLogger.warning('Bug report not sent (${e.runtimeType})');
      return const Err(NetworkFailure());
    }
  }
}
