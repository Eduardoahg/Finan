import 'dart:async';
import 'dart:io';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/feedback/data/supabase_bug_report_repository.dart';
import 'package:finan_app/features/feedback/domain/bug_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

void main() {
  const draft = BugReportDraft(kind: BugReportKind.idea, message: '  La pantalla se queda en blanco  ');

  SupabaseBugReportRepository repo(RpcCall rpc) => SupabaseBugReportRepository(
    rpc: rpc,
    appVersion: '0.4.0',
    platform: ReportPlatform.android,
    timeout: const Duration(milliseconds: 50),
  );

  test('sends only kind, trimmed message, version and platform', () async {
    String? function;
    Map<String, Object>? sent;
    final result = await repo((f, p) async {
      function = f;
      sent = p;
    }).submit(draft);

    expect(result.isOk, isTrue);
    expect(function, 'submit_bug_report');
    expect(sent, {
      'p_kind': 'idea',
      'p_message': 'La pantalla se queda en blanco',
      'p_app_version': '0.4.0',
      'p_platform': 'android',
    });
  });

  test('a short message fails without calling the server', () async {
    var called = false;
    final result = await repo((_, _) async => called = true).submit(
      const BugReportDraft(kind: BugReportKind.bug, message: 'corto'),
    );
    expect(called, isFalse);
    expect((result as Err).failure, isA<ValidationFailure>());
  });

  test('the server cap maps to RateLimitFailure', () async {
    final result = await repo(
      (_, _) async =>
          throw const PostgrestException(message: 'bug_report_rate_limited', code: 'P0001'),
    ).submit(draft);
    expect((result as Err).failure, isA<RateLimitFailure>());
  });

  test('a check violation maps to ValidationFailure', () async {
    final result = await repo(
      (_, _) async => throw const PostgrestException(message: 'check', code: '23514'),
    ).submit(draft);
    expect((result as Err).failure, isA<ValidationFailure>());
  });

  test('another server error maps to StorageFailure', () async {
    final result = await repo(
      (_, _) async => throw const PostgrestException(message: 'boom', code: '42501'),
    ).submit(draft);
    expect((result as Err).failure, isA<StorageFailure>());
  });

  test('no connection or a timeout maps to NetworkFailure', () async {
    final offline = await repo(
      (_, _) async => throw const SocketException('down'),
    ).submit(draft);
    expect((offline as Err).failure, isA<NetworkFailure>());

    final slow = await repo((_, _) => Completer<void>().future).submit(draft);
    expect((slow as Err).failure, isA<NetworkFailure>());
  });
}
