import 'dart:async';

import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/sync/sync_engine.dart';
import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/core/sync/sync_report.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/auth/domain/auth_mode.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/presentation/sign_out_dialog.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/sync/fake_sync_remote.dart';
import '../../loans/data/loan_fixture.dart';
import '../../loans/presentation/loan_ui_harness.dart';
import '../../sync/data/account_database_bootstrap_test.dart' show MemRegistry;
import '../../sync/fake_local_database_store.dart';
import '../fake_auth_repository.dart';

Future<void> _mount(
  WidgetTester tester,
  LoanFixture f,
  FakeAuthRepository repo, {
  bool cloud = true,
  FakeLocalDatabaseStore? store,
  FakeSyncRemote? remote,
  MemRegistry? registry,
  SyncEngine Function()? engine,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(f.db),
        clockProvider.overrideWithValue(f.clock),
        cloudEnabledProvider.overrideWithValue(cloud),
        if (cloud) connectivityMonitorProvider.overrideWithValue(null),
        if (cloud) authRepositoryProvider.overrideWithValue(repo),
        if (cloud) authStateProvider.overrideWith((ref) => repo.watchState()),
        // The account database is the overridden one: no first-sign-in setup.
        if (cloud) accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
        if (cloud) syncRemoteProvider.overrideWithValue(remote ?? FakeSyncRemote(userId: 'u1')),
        localDatabaseStoreProvider.overrideWithValue(store ?? FakeLocalDatabaseStore()),
        deviceRegistryProvider.overrideWithValue(registry ?? MemRegistry()),
        if (engine != null) syncEngineProvider.overrideWith((ref) => engine()),
      ],
      child: const FinanApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void _go(WidgetTester tester, String location) {
  final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
  container.read(routerProvider).go(location);
}

Future<void> _enterEmail(WidgetTester tester, String label, String email) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('sign-in-email-field')), email);
  await tester.tap(find.text('Enviar código'));
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester, {String email = 'Ana@Example.com'}) =>
    _enterEmail(tester, 'Iniciar sesión', email);

/// Engine whose counts are chosen by the test; its cycles never end.
class _CountingEngine extends Fake implements SyncEngine {
  Future<int> Function() pending = () async => 0;
  int rejected = 0;

  @override
  Future<SyncReport> syncOnce() => Completer<SyncReport>().future;
  @override
  Future<int> pendingCount() => pending();
  @override
  Future<int> rejectedCount() async => rejected;
  @override
  Future<int?> lastSuccessMs() async => null;
}

Future<void> _openSignOut(WidgetTester tester) async {
  _go(tester, Routes.userAccount);
  await _frames(tester);
  await tester.tap(find.text('Cerrar sesión'));
  await _frames(tester);
}

/// `pumpAndSettle` would wait forever for the spinner of a running cycle.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _deleteLocalBox = find.byKey(const ValueKey('sign-out-delete-local'));
final _signOutConfirm = find.byKey(const ValueKey('sign-out-confirm'));

const _signedInAna = AuthState.signedIn(email: 'ana@example.com', userId: 'u1');

void main() {
  testWidgets('more page hides Cuenta when cloud is disabled', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h.f, FakeAuthRepository(), cloud: false);
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Cuenta'), findsNothing);
    await h.dispose();

    final h2 = LoanUiHarness(tester);
    await h2.start();
    await _mount(tester, h2.f, FakeAuthRepository(initial: _signedInAna));
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Cuenta'), findsOneWidget);
    await h2.dispose();
  });

  testWidgets('sign-in requests a code with AuthMode.signIn then verifies', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    expect(find.byType(WelcomePage), findsOneWidget);
    await _signIn(tester);

    expect(repo.requested, ['ana@example.com']);
    expect(repo.modes, [AuthMode.signIn]);
    expect(find.text('Escribe el código'), findsOneWidget);
    expect(find.textContaining('ana@example.com'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('sign-in-code-field')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(repo.verified, [('ana@example.com', '123456')]);
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byType(DashboardPage), findsOneWidget);
    await h.dispose();
  });

  testWidgets('"Crear cuenta" sends AuthMode.signUp', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _enterEmail(tester, 'Crear cuenta', 'ana@example.com');
    expect(repo.modes, [AuthMode.signUp]);
    expect(find.text('Escribe el código'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('unknown email on sign-in offers sign-up with the email prefilled', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository()..requestResult = const Err(AccountNotFoundFailure());
    await _mount(tester, h.f, repo);
    await _signIn(tester);

    expect(find.text('No encontramos una cuenta con ese correo'), findsOneWidget);
    repo.requestResult = const Ok(null);
    await tester.tap(find.byKey(const ValueKey('switch-to-sign-up')));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byKey(const ValueKey('sign-in-email-field')));
    expect(field.controller!.text, 'Ana@Example.com');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(repo.modes, [AuthMode.signIn, AuthMode.signUp]);
    await h.dispose();
  });

  testWidgets('pasted "123 456" is accepted', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _signIn(tester);

    await tester.enterText(find.byKey(const ValueKey('sign-in-code-field')), '123 456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(repo.verified.single.$2, '123456');
    expect(find.byType(WelcomePage), findsNothing);
    await h.dispose();
  });

  testWidgets('network failure shows the message and keeps the form', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository()..requestResult = const Err(NetworkFailure());
    await _mount(tester, h.f, repo);
    await _signIn(tester);

    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.byKey(const ValueKey('sign-in-email-field')), findsOneWidget);
    repo.requestResult = const Ok(null);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el código'), findsOneWidget);

    repo.verifyResult = const Err(NetworkFailure());
    await tester.enterText(find.byKey(const ValueKey('sign-in-code-field')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.byKey(const ValueKey('sign-in-code-field')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('resend is disabled for 60 seconds and reuses the sign-up mode', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _enterEmail(tester, 'Crear cuenta', 'ana@example.com');

    Finder resend() => find.byKey(const ValueKey('resend-code'));
    bool enabled() => tester.widget<TextButton>(resend()).onPressed != null;

    expect(enabled(), isFalse);
    await tester.pump(const Duration(seconds: 59));
    expect(enabled(), isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(enabled(), isTrue);

    await tester.tap(resend());
    await tester.pump();
    await tester.pump();
    expect(repo.requested.length, 2);
    expect(repo.modes, [AuthMode.signUp, AuthMode.signUp]);
    expect(enabled(), isFalse);
    await tester.pump(const Duration(seconds: 61));
    expect(enabled(), isTrue);
    await h.dispose();
  });

  testWidgets('leaving the code page and coming back keeps the countdown', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _signIn(tester);
    expect(find.text('Reenviar código en 60 s'), findsOneWidget);

    await tester.tap(find.text('Cambiar correo'));
    await tester.pumpAndSettle();
    repo.wait = const Duration(seconds: 34, milliseconds: 200);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Reenviar código en 35 s'), findsOneWidget);
    expect(find.textContaining('Spam'), findsOneWidget);

    await tester.pump(const Duration(seconds: 36));
    await h.dispose();
  });

  testWidgets('delete requires typing ELIMINAR and returns to the welcome gate', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna);
    final store = FakeLocalDatabaseStore();
    await _mount(tester, h.f, repo, store: store, registry: MemRegistry()..adopted = 'u1');
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eliminar mi cuenta'));
    await tester.pumpAndSettle();
    final confirm = find.byKey(const ValueKey('delete-account-confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(find.byKey(const ValueKey('delete-account-field')), 'eliminar');
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('delete-account-field')), 'ELIMINAR');
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);

    // A failure keeps the dialog open and usable.
    repo.deleteResult = const Err(NetworkFailure());
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(repo.deleteCalls, 1);
    expect(store.deleted, isEmpty, reason: 'a failed deletion keeps the local data');

    repo.deleteResult = const Ok(null);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.deleteCalls, 2);
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(
      find.text('Cuenta eliminada. Sus datos se borraron de este dispositivo.'),
      findsOneWidget,
    );
    expect(store.deleted, ['finan_u1', 'finan']);
    await h.dispose();
  });

  testWidgets('sign out keeps local data and shows the welcome gate', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    ok(
      await h.query(
        () => h.f.accounts.save(
          Account(
            id: '',
            name: 'Cartera',
            type: AccountType.cash,
            currencyCode: 'DOP',
            openingBalanceMinor: 0,
            openingDate: DateTime(2026, 1),
          ),
        ),
      ),
    );
    final repo = FakeAuthRepository(initial: _signedInAna);
    final store = FakeLocalDatabaseStore();
    await _mount(tester, h.f, repo, store: store);
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('se conservan'), findsOneWidget);
    final box = find.byKey(const ValueKey('sign-out-delete-local'));
    expect(tester.widget<CheckboxListTile>(box).value, isFalse);
    await tester.tap(find.byKey(const ValueKey('sign-out-confirm')));
    await tester.pumpAndSettle();

    expect(repo.signOutCalls, 1);
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(store.deleted, isEmpty);
    final rows = await h.query(() => h.f.db.select(h.f.db.accounts).get());
    expect(rows.map((a) => a.name), contains('Cartera'));
    await h.dispose();
  });

  testWidgets('sign out with the box checked warns about pending changes and deletes the data', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna);
    final store = FakeLocalDatabaseStore();
    // The server refuses the session: the seeded rows stay pending.
    final remote = FakeSyncRemote(userId: 'u1')..session = null;
    await _mount(tester, h.f, repo, store: store, remote: remote);
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('cambios sin subir'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sign-out-delete-local')));
    await tester.pumpAndSettle();
    expect(find.textContaining('cambios sin subir. Si borras los datos'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sign-out-confirm')));
    await tester.pumpAndSettle();

    expect(repo.signOutCalls, 1);
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(store.deleted, ['finan_u1']);
    await h.dispose();
  });

  testWidgets('a server error on sign-out still deletes the data once the session ended', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final store = FakeLocalDatabaseStore();
    final repo = FakeAuthRepository(initial: _signedInAna)
      ..signOutResult = const Err(AuthFailure('El servidor tuvo un problema'));
    await _mount(tester, h.f, repo, store: store, registry: MemRegistry()..adopted = 'u1');
    await _openSignOut(tester);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    await tester.tap(_signOutConfirm);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(store.deleted, ['finan_u1', 'finan']);
    await h.dispose();
  });

  testWidgets('a sign-out that keeps the session deletes nothing and says why', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final store = FakeLocalDatabaseStore();
    final repo = FakeAuthRepository(initial: _signedInAna)
      ..signOutEndsSession = false
      ..signOutResult = const Err(AuthFailure('El servidor tuvo un problema'));
    await _mount(tester, h.f, repo, store: store);
    await _openSignOut(tester);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    await tester.tap(_signOutConfirm);
    await tester.pumpAndSettle();
    expect(find.text('El servidor tuvo un problema'), findsOneWidget);
    expect(store.deleted, isEmpty);
    await h.dispose();
  });

  testWidgets('changes the server refused count as unsynced in the sign-out warning', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final engine = _CountingEngine()
      ..pending = (() async => 2)
      ..rejected = 3;
    await _mount(tester, h.f, FakeAuthRepository(initial: _signedInAna), engine: () => engine);
    await _openSignOut(tester);
    expect(find.textContaining('se conservan'), findsOneWidget);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    expect(find.textContaining('Tienes 5 cambios sin subir'), findsOneWidget);
    expect(find.textContaining('se conservan'), findsNothing);
    expect(find.textContaining('se borrarán de este dispositivo'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('deleting the data waits for the unsynced count', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final count = Completer<int>();
    final engine = _CountingEngine()..pending = (() => count.future);
    await _mount(tester, h.f, FakeAuthRepository(initial: _signedInAna), engine: () => engine);
    await _openSignOut(tester);
    bool enabled() => tester.widget<FilledButton>(_signOutConfirm).onPressed != null;
    expect(enabled(), isTrue, reason: 'keeping the data needs no count');
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    expect(enabled(), isFalse);
    count.complete(1);
    await _frames(tester);
    expect(enabled(), isTrue);
    expect(find.textContaining('Tienes 1 cambio sin subir'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('in a browser the box starts checked, with its warning, and can be unchecked', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final engine = _CountingEngine()..pending = (() async => 2);
    await _mount(tester, h.f, FakeAuthRepository(initial: _signedInAna), engine: () => engine);
    _go(tester, Routes.userAccount);
    await _frames(tester);
    Future<bool?> open() => showDialog<bool>(
      context: tester.element(find.text('Cerrar sesión')),
      builder: (_) => const SignOutDialog(deleteLocal: true),
    );

    var answer = open();
    await _frames(tester);
    expect(tester.widget<CheckboxListTile>(_deleteLocalBox).value, isTrue);
    expect(find.textContaining('Tienes 2 cambios sin subir'), findsOneWidget);
    await tester.tap(_signOutConfirm);
    await _frames(tester);
    expect(await answer, isTrue);

    answer = open();
    await _frames(tester);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    await tester.tap(_signOutConfirm);
    await _frames(tester);
    expect(await answer, isFalse);
    await h.dispose();
  });

  testWidgets('a failed unsynced count still warns', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final engine = _CountingEngine()..pending = (() async => throw StateError('db'));
    await _mount(tester, h.f, FakeAuthRepository(initial: _signedInAna), engine: () => engine);
    await _openSignOut(tester);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    expect(find.textContaining('No se pudo comprobar si tienes cambios sin subir'), findsOneWidget);
    expect(tester.widget<FilledButton>(_signOutConfirm).onPressed, isNotNull);
    await h.dispose();
  });

  testWidgets('a failed local deletion after sign-out is said and retried at the next start', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final store = FakeLocalDatabaseStore()..deleteError = StateError('file in use');
    final registry = MemRegistry();
    await _mount(
      tester,
      h.f,
      FakeAuthRepository(initial: _signedInAna),
      store: store,
      registry: registry,
    );
    await _openSignOut(tester);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    await tester.tap(_signOutConfirm);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(
      find.text(
        'No se pudieron borrar todos los datos de este dispositivo. Se intentará de nuevo al abrir la app.',
      ),
      findsOneWidget,
    );
    expect(store.deleted, isEmpty);

    // Next start, signed out.
    store.deleteError = null;
    await tester.pumpWidget(const SizedBox());
    await _mount(tester, h.f, FakeAuthRepository(), store: store, registry: registry);
    expect(store.deleted, ['finan_u1']);
    await h.dispose();
  });

  testWidgets('a failed local deletion that was not remembered promises no retry', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final store = FakeLocalDatabaseStore()..deleteError = StateError('file in use');
    final registry = MemRegistry()..failPending = true;
    await _mount(
      tester,
      h.f,
      FakeAuthRepository(initial: _signedInAna),
      store: store,
      registry: registry,
    );
    await _openSignOut(tester);
    await tester.tap(_deleteLocalBox);
    await _frames(tester);
    await tester.tap(_signOutConfirm);
    await tester.pumpAndSettle();
    expect(find.textContaining('No se pudieron borrar todos los datos'), findsOneWidget);
    expect(find.textContaining('Se intentará de nuevo'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await _mount(
      tester,
      h.f,
      FakeAuthRepository(initial: _signedInAna),
      store: store,
      registry: registry,
    );
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar mi cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('delete-account-field')), 'ELIMINAR');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('delete-account-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cuenta eliminada, pero no se pudieron borrar'), findsOneWidget);
    expect(find.textContaining('Se intentará de nuevo'), findsNothing);
    await h.dispose();
  });

  for (final failed in [false, true]) {
    testWidgets('the deleted-account message is shown when erasing outlives the dialog '
        '(erase ${failed ? 'fails' : 'works'})', (tester) async {
      final h = LoanUiHarness(tester);
      await h.start();
      final store = FakeLocalDatabaseStore()
        ..deleteDelay = const Duration(seconds: 2)
        ..deleteError = failed ? StateError('file in use') : null;
      await _mount(tester, h.f, FakeAuthRepository(initial: _signedInAna), store: store);
      _go(tester, Routes.userAccount);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar mi cuenta'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('delete-account-field')), 'ELIMINAR');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('delete-account-confirm')));
      await _frames(tester);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byKey(const ValueKey('delete-account-field')), findsNothing);
      expect(find.textContaining('Cuenta eliminada'), findsNothing, reason: 'still erasing');
      await _frames(tester);
      await _frames(tester);
      expect(
        find.text(
          failed
              ? 'Cuenta eliminada, pero no se pudieron borrar todos sus datos de este dispositivo. '
                    'Se intentará de nuevo al abrir la app.'
              : 'Cuenta eliminada. Sus datos se borraron de este dispositivo.',
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await h.dispose();
    });
  }

  testWidgets('account gone deletes the local database', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna);
    final store = FakeLocalDatabaseStore();
    await _mount(tester, h.f, repo, registry: MemRegistry()..adopted = 'u1', store: store);

    await repo.signOutGoneAccount('u1');
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(store.deleted, ['finan_u1']);
    await h.dispose();
  });

  testWidgets('the sync engine finding the account gone deletes the local database', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna);
    final store = FakeLocalDatabaseStore();
    final remote = FakeSyncRemote(userId: 'u1')
      ..failOnCall(1, error: const SyncAuthException.accountGone());
    await _mount(
      tester,
      h.f,
      repo,
      registry: MemRegistry()..adopted = 'u1',
      store: store,
      remote: remote,
    );
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(store.deleted, ['finan_u1']);
    await h.dispose();
  });

  testWidgets('a network error never deletes the local database', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna);
    final store = FakeLocalDatabaseStore();
    final remote = FakeSyncRemote(userId: 'u1')..failOnCall(1, error: const SyncNetworkException());
    await _mount(tester, h.f, repo, store: store, remote: remote);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6)); // the backoff retry
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsNothing);
    expect(repo.signOutCalls, 0);
    expect(store.deleted, isEmpty);
    await h.dispose();
  });

  testWidgets('resend rate limited shows the wait message and restarts the countdown', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _signIn(tester);

    Finder resend() => find.byKey(const ValueKey('resend-code'));
    await tester.pump(const Duration(seconds: 61));
    expect(tester.widget<TextButton>(resend()).onPressed, isNotNull);

    repo.requestResult = const Err(RateLimitFailure());
    await tester.tap(resend());
    await tester.pump();
    await tester.pump();

    expect(find.text(const RateLimitFailure().message), findsOneWidget);
    expect(tester.widget<TextButton>(resend()).onPressed, isNull);
    expect(find.text('Reenviar código en 60 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await h.dispose();
  });

  testWidgets('delete dialog cannot be dismissed while deleting', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna)..deleteGate = Completer<void>();
    await _mount(tester, h.f, repo);
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eliminar mi cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete-account-field')), findsNothing);

    await tester.tap(find.text('Eliminar mi cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('delete-account-field')), 'ELIMINAR');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('delete-account-confirm')));
    await tester.pump();
    expect(repo.deleteCalls, 1);

    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('delete-account-field')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('delete-account-field')), findsOneWidget);

    repo.deleteGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete-account-field')), findsNothing);
    await h.dispose();
  });
}
