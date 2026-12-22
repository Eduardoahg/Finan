import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/app_version.dart';
import '../auth/providers.dart';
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

/// Sends anonymous reports; `null` when the cloud is not configured, so the
/// screen is not offered.
@riverpod
BugReportRepository? bugReportRepository(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  final client = Supabase.instance.client;
  return SupabaseBugReportRepository(
    rpc: (function, params) => client.rpc<void>(function, params: params),
    appVersion: appVersion,
    platform: currentReportPlatform(),
  );
}
