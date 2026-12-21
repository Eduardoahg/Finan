import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/inbox/data/drift_inbox_repository.dart';
import 'package:finan_app/features/inbox/domain/captured_notification.dart';
import 'package:finan_app/features/inbox/domain/inbox_repository.dart';
import 'package:finan_app/features/inbox/domain/notification_capture.dart';
import 'package:finan_app/features/inbox/domain/notification_ingestor.dart';
import 'package:finan_app/features/settings/data/drift_settings_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Clock extends Clock {
  @override
  DateTime now() => DateTime(2026, 12, 20, 9);

  @override
  int nowUtcMs() => now().toUtc().millisecondsSinceEpoch;
}

class FakeNotificationCapture implements NotificationCapture {
  FakeNotificationCapture(this.queue);

  List<CapturedNotification> queue;
  bool isSupported = true;
  int drains = 0;
  final acked = <List<String>>[];
  bool throwOnAck = false;

  @override
  bool get supported => isSupported;

  @override
  Future<List<CapturedNotification>> drain() async {
    drains++;
    return List.of(queue);
  }

  @override
  Future<void> ack(List<String> ids) async {
    if (throwOnAck) throw StateError('app closed');
    acked.add(ids);
    queue = queue.where((n) => !ids.contains(n.id)).toList();
  }

  @override
  Future<CaptureStatus> status() async => CaptureStatus.off;
  @override
  Future<void> openAccessSettings() async {}
  @override
  Future<void> openAppInfo() async {}
  @override
  Future<List<LaunchableApp>> listLaunchableApps() async => const [];
  @override
  Future<void> setConfig({required bool enabled, required Set<String> packages}) async {}
  @override
  Future<void> clear() async => queue = [];
}

/// Fails for one notification id, delegates the rest.
class _FlakyInbox implements InboxRepository {
  _FlakyInbox(this._inner, this.failId);
  final InboxRepository _inner;
  final String failId;

  @override
  Future<Result<NotificationOutcome>> addFromNotification(CapturedNotification n) =>
      n.id == failId ? Future.value(const Err(NotFoundFailure())) : _inner.addFromNotification(n);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CapturedNotification _notif(String id, String text, {int at = 1000}) => CapturedNotification(
  id: id,
  packageName: 'do.bank.app',
  appLabel: 'Banco',
  postedAtMs: at,
  notificationKey: 'key-$id',
  text: text,
);

void main() {
  late AppDatabase db;
  late DriftInboxRepository inbox;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final clock = _Clock();
    final ids = IdGenerator();
    final accounts = DriftAccountRepository(db, clock, ids);
    final txs = DriftTransactionRepository(
      db,
      clock,
      ids,
      DriftCounterpartyRepository(db, clock, ids),
    );
    inbox = DriftInboxRepository(db, clock, ids, txs, accounts, DriftSettingsRepository(db, clock));
    await accounts.save(
      Account(
        id: '',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
        last4: '1111',
      ),
    );
  });
  tearDown(() => db.close());

  const readable = 'Consumo RD\$649.98 terminada en 1111 el 19/12/2026 en HELADOS';
  const other = 'Consumo RD\$100.00 terminada en 1111 el 19/12/2026 en TIENDA';

  test('drains, stores and acks every entry', () async {
    final capture = FakeNotificationCapture([_notif('a', readable), _notif('b', other, at: 2000)]);
    final n = await NotificationIngestor(capture, inbox).run();
    expect(n, 2);
    expect(capture.acked.single, ['a', 'b']);
    expect(await inbox.watchPending().first, hasLength(2));
  });

  test('an entry the inbox fails on is not acked', () async {
    final capture = FakeNotificationCapture([_notif('a', readable), _notif('b', other, at: 2000)]);
    final n = await NotificationIngestor(capture, _FlakyInbox(inbox, 'a')).run();
    expect(n, 1);
    expect(capture.acked.single, ['b']);
    expect(capture.queue.map((e) => e.id), ['a']);
  });

  test('running twice after a crash before ack adds nothing new', () async {
    final capture = FakeNotificationCapture([_notif('a', readable)])..throwOnAck = true;
    final ingestor = NotificationIngestor(capture, inbox);
    await expectLater(ingestor.run(), throwsStateError);
    expect(await inbox.watchPending().first, hasLength(1));
    capture.throwOnAck = false;
    expect(await ingestor.run(), 1);
    expect(await inbox.watchPending().first, hasLength(1));
    expect(capture.queue, isEmpty);
  });

  test('unsupported platform does nothing', () async {
    final capture = FakeNotificationCapture([_notif('a', readable)])..isSupported = false;
    expect(await NotificationIngestor(capture, inbox).run(), 0);
    expect(capture.drains, 0);
    expect(await inbox.watchPending().first, isEmpty);
  });
}
