import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/recurring/data/drift_recurring_repository.dart';
import 'package:finan_app/features/recurring/domain/notice_builder.dart';
import 'package:finan_app/features/recurring/domain/notice_environment.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recurring_fixture.dart';

class _Texts implements NoticeTexts {
  @override
  String title() => 'T';
  @override
  String lastChanceTitle() => 'LAST';
  @override
  String body(String name, String date, String reason) => '$name|$date';
  @override
  String lastChanceBody(String name, String date, String reason, String amount) =>
      '$name|$date|$amount';
  @override
  String reason(PendingReason reason, {required String from, required String to}) => reason.name;
}

class _Recorder implements NotificationScheduler {
  final calls = <List<ScheduledNotice>>[];
  @override
  Future<void> sync(List<ScheduledNotice> notices) async => calls.add(notices);
}

void main() {
  late RecurringFixture f;
  late _Recorder scheduler;
  late DriftRecurringRepository repo;
  var privacy = false;
  var envThrows = false;

  setUp(() {
    privacy = false;
    envThrows = false;
    f = RecurringFixture(DateTime(2026, 12, 10, 8));
    scheduler = _Recorder();
    repo = DriftRecurringRepository(
      f.db,
      f.clock,
      IdGenerator(),
      f.txs,
      DriftCounterpartyRepository(f.db, f.clock, IdGenerator()),
      scheduler: scheduler,
      noticeEnvironment: () {
        if (envThrows) throw StateError('boom');
        return NoticeEnvironment(privacyMode: privacy, texts: _Texts());
      },
    );
  });
  tearDown(() => f.close());

  Future<String> askRule() async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await repo.save(f.draft(acc.id, mode: RecurringMode.ask)));
    return rule.id;
  }

  test('runGenerator envia los 4 avisos del item abierto', () async {
    await askRule();
    await repo.runGenerator();
    expect(scheduler.calls.last, hasLength(4));
    final rows = await f.notices();
    expect(rows.single.noticesSent, 0);
  });

  test('item resuelto: sus avisos desaparecen de la lista enviada', () async {
    final id = await askRule();
    await repo.runGenerator();
    expect(scheduler.calls.last, hasLength(4));
    ok(await repo.skip(id, '2026-12-01'));
    expect(scheduler.calls.last, isEmpty);
  });

  test('item a 47 d + 1 min: expirado, en autoSkipped, regla avanzada', () async {
    final id = await askRule();
    await repo.runGenerator();
    f.clock.current = DateTime(2027, 1, 26, 9, 1);
    final report = await repo.runGenerator();
    expect(report.expired, 1);
    final skipped = await repo.watchAutoSkipped().first;
    expect(skipped.map((e) => e.dueOn), ['2026-12-01']);
    expect((await repo.getById(id))!.nextDueOn, '2027-01-01');
  });

  test('un minuto antes de las 47 d no expira', () async {
    await askRule();
    await repo.runGenerator();
    f.clock.current = DateTime(2027, 1, 26, 8, 59);
    expect((await repo.runGenerator()).expired, 0);
  });

  test('reloj atras: no expira, no baja noticesSent ni reprograma pasados', () async {
    await askRule();
    await repo.runGenerator();
    f.clock.current = DateTime(2026, 12, 26, 10);
    await repo.runGenerator();
    expect((await f.notices()).single.noticesSent, 1);
    expect(scheduler.calls.last, hasLength(3));

    f.clock.current = DateTime(2026, 12, 10, 8);
    final report = await repo.runGenerator();
    expect(report.expired, 0);
    final row = (await f.notices()).single;
    expect(row.noticesSent, 1);
    expect(row.resolvedAt, isNull);
    // The day-15 notice already fired: it must not be scheduled again.
    expect(scheduler.calls.last, hasLength(3));
    expect(
      scheduler.calls.last.every((n) => n.title != 'T' || n.at.isAfter(DateTime(2026, 12, 25, 9))),
      isTrue,
    );
  });

  test('privacidad activada: syncNotices quita el monto del lastChance', () async {
    await askRule();
    await repo.runGenerator();
    final withAmount = scheduler.calls.last.last.body;
    privacy = true;
    await repo.syncNotices();
    final body = scheduler.calls.last.last.body;
    expect(body.split('|'), hasLength(withAmount.split('|').length - 1));
  });

  test('environment que lanza no rompe skip', () async {
    final id = await askRule();
    await repo.runGenerator();
    envThrows = true;
    expect(await repo.skip(id, '2026-12-01'), isA<Ok<void>>());
    await repo.syncNotices();
  });
}
