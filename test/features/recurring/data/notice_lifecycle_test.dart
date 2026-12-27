import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/recurring/data/drift_recurring_repository.dart';
import 'package:finan_app/features/recurring/domain/notice_builder.dart';
import 'package:finan_app/features/recurring/domain/notice_environment.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recurring_fixture.dart';

class _Texts implements NoticeTexts {
  @override
  String dueTitle() => 'DUE';
  @override
  String dueBody(String name, String date, {required bool automatic}) =>
      '$name|$date|${automatic ? 'auto' : 'ask'}';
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

  /// The 15/25/30/45 day reminders of the last sync.
  List<ScheduledNotice> reminders() => [
    for (final n in scheduler.calls.last)
      if (n.title != 'DUE') n,
  ];

  /// Times of the due-date notices of the last sync.
  List<DateTime> due() => [
    for (final n in scheduler.calls.last)
      if (n.title == 'DUE') n.at,
  ];

  test('runGenerator envia los 4 avisos del item abierto', () async {
    await askRule();
    await repo.runGenerator();
    expect(reminders(), hasLength(4));
    final rows = await f.notices();
    expect(rows.single.noticesSent, 0);
  });

  test('item resuelto: sus avisos desaparecen de la lista enviada', () async {
    final id = await askRule();
    await repo.runGenerator();
    expect(reminders(), hasLength(4));
    ok(await repo.skip(id, '2026-12-01'));
    expect(reminders(), isEmpty);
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
    expect(reminders(), hasLength(3));

    f.clock.current = DateTime(2026, 12, 10, 8);
    final report = await repo.runGenerator();
    expect(report.expired, 0);
    final row = (await f.notices()).single;
    expect(row.noticesSent, 1);
    expect(row.resolvedAt, isNull);
    // The day-15 notice already fired: it must not be scheduled again.
    expect(reminders(), hasLength(3));
    expect(
      reminders().every((n) => n.title != 'T' || n.at.isAfter(DateTime(2026, 12, 25, 9))),
      isTrue,
    );
  });

  test('privacidad activada: syncNotices quita el monto del lastChance', () async {
    await askRule();
    await repo.runGenerator();
    final withAmount = reminders().last.body;
    privacy = true;
    await repo.syncNotices();
    final body = reminders().last.body;
    expect(body.split('|'), hasLength(withAmount.split('|').length - 1));
  });

  test('environment que lanza no rompe skip', () async {
    final id = await askRule();
    await repo.runGenerator();
    envThrows = true;
    expect(await repo.skip(id, '2026-12-01'), isA<Ok<void>>());
    await repo.syncNotices();
  });

  group('aviso el dia que toca', () {
    for (final mode in RecurringMode.values) {
      test('${mode.name}: al guardar se programan las proximas 5 fechas a las 9:00', () async {
        final acc = await f.newAccount('DOP');
        ok(await repo.save(f.draft(acc.id, startOn: '2026-12-20', mode: mode)));
        expect(due(), [
          DateTime(2026, 12, 20, 9),
          DateTime(2027, 1, 20, 9),
          DateTime(2027, 2, 20, 9),
          DateTime(2027, 3, 20, 9),
          DateTime(2027, 4, 20, 9),
        ]);
      });
    }

    test('usa la hora de la regla, tambien hoy', () async {
      final acc = await f.newAccount('DOP');
      final rule = ok(
        await repo.save(f.draft(acc.id, startOn: '2026-12-10', noticeMinute: 8 * 60 + 5)),
      );
      expect(rule.noticeMinute, 485);
      expect(due().first, DateTime(2026, 12, 10, 8, 5));
      ok(await repo.save(f.draft(acc.id, startOn: '2026-12-10').copyWith(id: rule.id)));
      expect(due().first, DateTime(2026, 12, 10, 9));
    });

    test('hora de hoy ya pasada: empieza en la fecha siguiente', () async {
      final acc = await f.newAccount('DOP');
      ok(await repo.save(f.draft(acc.id, startOn: '2026-12-10', noticeMinute: 7 * 60)));
      expect(due().first, DateTime(2027, 1, 10, 7));
    });

    test('automatica ya registrada hoy: su aviso de hoy sigue', () async {
      final acc = await f.newAccount('DOP');
      ok(await repo.save(f.draft(acc.id, startOn: '2026-12-10', noticeMinute: 600)));
      expect((await repo.runGenerator()).posted, 1);
      expect(due().first, DateTime(2026, 12, 10, 10));
    });

    test('automatica de una sola vez: avisa aunque la regla ya termino', () async {
      final acc = await f.newAccount('DOP');
      ok(await repo.save(f.draft(acc.id, startOn: '2026-12-10', maxOccurrences: 1)));
      expect((await repo.runGenerator()).posted, 1);
      expect(due(), [DateTime(2026, 12, 10, 9)]);
    });

    test('por confirmar: saltar la de hoy cancela su aviso', () async {
      final acc = await f.newAccount('DOP');
      final rule = ok(
        await repo.save(f.draft(acc.id, startOn: '2026-12-10', mode: RecurringMode.ask)),
      );
      await repo.runGenerator();
      expect(due().first, DateTime(2026, 12, 10, 9));
      ok(await repo.skip(rule.id, '2026-12-10'));
      expect(due().first, DateTime(2027, 1, 10, 9));
    });

    test('pausar y borrar quitan los avisos; reanudar los devuelve', () async {
      final acc = await f.newAccount('DOP');
      final rule = ok(await repo.save(f.draft(acc.id, startOn: '2026-12-20')));
      ok(await repo.pause(rule.id));
      expect(due(), isEmpty);
      ok(await repo.resume(rule.id));
      expect(due(), hasLength(5));
      ok(await repo.delete(rule.id));
      expect(due(), isEmpty);
    });

    test('no pasa de la fecha final', () async {
      final acc = await f.newAccount('DOP');
      ok(await repo.save(f.draft(acc.id, startOn: '2026-12-20', endOn: '2027-01-31')));
      expect(due(), [DateTime(2026, 12, 20, 9), DateTime(2027, 1, 20, 9)]);
    });

    test('hacer recurrente programa los avisos, sin el movimiento original', () async {
      final acc = await f.newAccount('DOP');
      final tx = ok(
        await f.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: acc.id,
            amountMinor: 1000,
            occurredAt: DateTime(2026, 12, 10, 7),
          ),
        ),
      );
      ok(await repo.createFromTransaction(tx.id, f.draft(acc.id)));
      expect(due().first, DateTime(2027, 1, 10, 9));
      await repo.runGenerator();
      expect(due().first, DateTime(2027, 1, 10, 9));
    });

    test('sin montos y con ids distintos', () async {
      final acc = await f.newAccount('DOP');
      ok(await repo.save(f.draft(acc.id, startOn: '2026-12-20')));
      final list = scheduler.calls.last;
      expect({for (final n in list) n.id}, hasLength(5));
      expect(list.first.body, 'Netflix|20 dic 2026|auto');
    });

    test('hora fuera de rango: error de validacion', () async {
      final acc = await f.newAccount('DOP');
      for (final minute in [-1, 1440]) {
        final result = await repo.save(f.draft(acc.id, noticeMinute: minute));
        expect(result, isA<Err<RecurringRule>>());
        final failure = (result as Err<RecurringRule>).failure as ValidationFailure;
        expect(failure.fieldErrors.keys, ['noticeTime']);
      }
    });
  });
}
