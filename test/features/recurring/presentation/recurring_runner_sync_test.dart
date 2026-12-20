import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:finan_app/features/recurring/domain/recurring_repository.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/recurring/presentation/recurring_runner.dart';
import 'package:finan_app/features/recurring/providers.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/presentation/sync_runner.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../core/sync/fake_sync_remote.dart';
import '../../auth/fake_auth_repository.dart';
import '../data/recurring_fixture.dart';

/// A server whose answers can be held back.
class _HeldRemote extends FakeSyncRemote {
  _HeldRemote() : super(userId: 'u1');

  Completer<void>? gate;

  @override
  Future<int> serverNowMs() async {
    await gate?.future;
    return super.serverNowMs();
  }
}

class _Recorder implements NotificationScheduler {
  final calls = <List<ScheduledNotice>>[];

  @override
  Future<void> sync(List<ScheduledNotice> notices) async => calls.add(notices);
}

class _MockRecurring extends Mock implements RecurringRepository {}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late RecurringFixture f;
  late _HeldRemote remote;
  late _Recorder os;
  late FakeAuthRepository auth;

  Future<T> query<T>(WidgetTester tester, Future<T> Function() body) async {
    T? value;
    var done = false;
    body().then((v) {
      value = v;
      done = true;
    }).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(done, isTrue);
    return value as T;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> pumpRunner(WidgetTester tester, {RecurringRepository? recurring}) async {
    f = RecurringFixture(DateTime(2026, 12, 10, 8));
    remote = _HeldRemote();
    os = _Recorder();
    auth = FakeAuthRepository(
      initial: const AuthState.signedIn(email: 'a@x.test', userId: 'u1'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
          cloudEnabledProvider.overrideWithValue(true),
          connectivityMonitorProvider.overrideWithValue(null),
          authRepositoryProvider.overrideWithValue(auth),
          accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
          syncRemoteProvider.overrideWithValue(remote),
          notificationSchedulerProvider.overrideWithValue(os),
          if (recurring != null) recurringRepositoryProvider.overrideWithValue(recurring),
        ],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SyncRunner(child: RecurringRunner(child: SizedBox())),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, f.close);
  }

  Future<void> saveDueRule(WidgetTester tester) async {
    final acc = await query(tester, () => f.newAccount('DOP'));
    await query(
      tester,
      () async => ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-05', maxOccurrences: 1))),
    );
  }

  void background(WidgetTester tester) => tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);

  void foreground(WidgetTester tester) => tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

  testWidgets('on resume the generator waits for the cycle of that resume', (tester) async {
    await pumpRunner(tester);
    background(tester);
    await saveDueRule(tester);
    remote.gate = Completer<void>();
    foreground(tester);
    await settle(tester);
    expect(await query(tester, f.allTransactions), isEmpty);

    remote.gate!.complete();
    await settle(tester);
    expect(await query(tester, f.allTransactions), hasLength(1));
    await close(tester);
  });

  testWidgets('a server that never answers does not stop the generator', (tester) async {
    await pumpRunner(tester);
    background(tester);
    await saveDueRule(tester);
    remote.gate = Completer<void>();
    foreground(tester);
    await tester.pump(RecurringRunner.syncWait);
    await settle(tester);
    expect(await query(tester, f.allTransactions), hasLength(1));
    remote.gate!.complete();
    await settle(tester);
    await close(tester);
  });

  testWidgets('a call during a run becomes one more run', (tester) async {
    final recurring = _MockRecurring();
    final gates = <Completer<GeneratorReport>>[];
    when(recurring.runGenerator).thenAnswer((_) {
      gates.add(Completer<GeneratorReport>());
      return gates.last.future;
    });
    when(recurring.syncNotices).thenAnswer((_) async {});
    await pumpRunner(tester, recurring: recurring);
    expect(gates, hasLength(1));

    for (var i = 0; i < 3; i++) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
    await settle(tester);
    expect(gates, hasLength(1));
    gates.first.completeError(StateError('stop'));
    await settle(tester);
    expect(gates, hasLength(2));
    gates.last.completeError(StateError('stop'));
    await settle(tester);
    expect(gates, hasLength(2));
    await close(tester);
  });

  testWidgets('notices end with the session and come back with the next one', (tester) async {
    await pumpRunner(tester);
    final acc = await query(tester, () => f.newAccount('DOP'));
    await query(
      tester,
      () async =>
          ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-10', mode: RecurringMode.ask))),
    );
    foreground(tester);
    await settle(tester);
    expect(os.calls.last, isNotEmpty);
    final container = ProviderScope.containerOf(tester.element(find.byType(RecurringRunner)));
    final oldHub = container.read(noticeHubProvider);

    auth.emit(const AuthState.local());
    await settle(tester);
    expect(os.calls.last, isEmpty);

    // A sync of the old session that ends late schedules nothing.
    await oldHub.update('recurring', [
      ScheduledNotice(id: 1, at: DateTime(2027), title: 't', body: 'b'),
    ]);
    expect(os.calls.last, isEmpty);

    auth.emit(const AuthState.signedIn(email: 'b@x.test', userId: 'u2'));
    await settle(tester);
    expect(os.calls.last, isNotEmpty);
    await close(tester);
  });

  testWidgets('starting signed out cancels what an earlier version left', (tester) async {
    await pumpRunner(tester);
    auth.emit(const AuthState.local());
    await settle(tester);
    expect(os.calls.last, isEmpty);
    await close(tester);
  });
}
