import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/app_version.dart';
import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../auth/providers.dart';
import 'data/bug_report_quota_store.dart';
import 'data/limited_bug_report_repository.dart';
import 'data/supabase_bug_report_repository.dart';
import 'domain/bug_report.dart';

part 'providers.g.dart';

/// The platform this build runs on, as reports name it.
ReportPlatform currentReportPlatform() {
  if (kIsWeb) return ReportPlatform.web;
  return defaultTargetPlatform == TargetPlatform.android
      ? ReportPlatform.android
      : ReportPlatform.windows;
}

/// Sends anonymous reports, at most [kBugReportsPerDay] a day from this
/// device; `null` when the cloud is not configured, so the
/// screen is not offered.
@riverpod
BugReportRepository? bugReportRepository(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  final client = Supabase.instance.client;
  final store = BugReportQuotaStore(ref.watch(appDatabaseProvider));
  final clock = ref.watch(clockProvider);
  return LimitedBugReportRepository(
    inner: SupabaseBugReportRepository(
      rpc: (function, params) => client.rpc<void>(function, params: params),
      appVersion: appVersion,
      platform: currentReportPlatform(),
    ),
    readSent: store.read,
    writeSent: store.write,
    nowUtcMs: clock.nowUtcMs,
  );
}
