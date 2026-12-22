import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/feedback/data/limited_bug_report_repository.dart';
import 'package:finan_app/features/feedback/domain/bug_report.dart';
import 'package:flutter_test/flutter_test.dart';

class _Inner implements BugReportRepository {
  Result<void> result = const Ok(null);
  int calls = 0;

  @override
  Future<Result<void>> submit(BugReportDraft draft) async {
    calls++;
    return result;
  }
}

void main() {
  const draft = BugReportDraft(kind: BugReportKind.bug, message: 'La app se cierra al abrir');
  const hour = 3600 * 1000;
  late _Inner inner;
  late List<int> stored;
  late int now;

  LimitedBugReportRepository repo() => LimitedBugReportRepository(
    inner: inner,
    readSent: () async => stored,
    writeSent: (sent) async => stored = sent,
    nowUtcMs: () => now,
  );

  setUp(() {
    inner = _Inner();
    stored = [];
    now = 100 * hour;
  });

  test('allows 5 reports in 24 hours and refuses the 6th without calling the server', () async {
    for (var i = 0; i < 5; i++) {
      now += 1000;
      expect((await repo().submit(draft)).isOk, isTrue);
    }
    final sixth = await repo().submit(draft);

    expect(inner.calls, 5);
    final failure = (sixth as Err).failure;
    expect(failure, isA<RateLimitFailure>());
    expect(failure.message, contains('5 reportes hoy'));
  });

  test('a report older than 24 hours no longer counts and is dropped', () async {
    stored = [now - 25 * hour, now - 2 * hour, now - hour, now - 3, now - 2];
    expect((await repo().submit(draft)).isOk, isTrue);
    expect(stored, [now - 2 * hour, now - hour, now - 3, now - 2, now]);
  });

  test('a failed send is not counted', () async {
    inner.result = const Err(NetworkFailure());
    await repo().submit(draft);
    expect(stored, isEmpty);
  });

  test('times in the future (clock moved back) still count', () async {
    stored = List.filled(5, now + hour);
    expect((await repo().submit(draft)).isOk, isFalse);
    expect(inner.calls, 0);
  });
}
