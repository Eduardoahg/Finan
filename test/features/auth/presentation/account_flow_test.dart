import 'dart:async';

import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/auth/domain/auth_input.dart';
import 'package:finan_app/features/auth/domain/auth_mode.dart';
import 'package:finan_app/features/auth/domain/auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart';
import '../../loans/presentation/loan_ui_harness.dart';

/// In-memory [AuthRepository]. Like the real one, a repeated request for
/// the same email does not re-emit `codeSent`.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthState initial = const AuthState.local()}) : state = initial;

  AuthState state;
  final _changes = StreamController<AuthState>.broadcast();
  final requested = <String>[];
  final verified = <(String, String)>[];
  var signOutCalls = 0;
  var deleteCalls = 0;
  Result<void> requestResult = const Ok(null);
  Result<void> verifyResult = const Ok(null);
  Result<void> deleteResult = const Ok(null);
  Completer<void>? deleteGate;

  void _emit(AuthState s) {
    state = s;
    _changes.add(s);
  }

  @override
  AuthState get current => state;

  @override
  Stream<AuthState> watchState() => Stream.multi((c) {
    c.add(state);
    final sub = _changes.stream.listen(c.add);
    c.onCancel = sub.cancel;
  });

  @override
  Future<Result<void>> requestCode(String email, {required AuthMode mode}) async {
    requested.add(normalizeEmail(email) ?? email);
    final r = requestResult;
    if (r is Ok<void> && state is! AuthCodeSent) _emit(AuthState.codeSent(email));
    return r;
  }

  @override
  Future<Result<void>> verifyCode(String email, String code) async {
    final clean = normalizeOtp(code);
    if (clean == null) {
      return const Err(ValidationFailure({'code': 'El código tiene 6 dígitos'}));
    }
    verified.add((email, clean));
    final r = verifyResult;
    if (r is Ok<void>) _emit(AuthState.signedIn(email: email, userId: 'u1'));
    return r;
  }

  @override
  Future<Result<void>> signOut() async {
    signOutCalls++;
    _emit(const AuthState.local());
    return const Ok(null);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    deleteCalls++;
    await deleteGate?.future;
    final r = deleteResult;
    if (r is Ok<void>) _emit(const AuthState.local());
    return r;
  }
}

Future<void> _mount(
  WidgetTester tester,
  LoanFixture f,
  FakeAuthRepository repo, {
  bool cloud = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(f.db),
        clockProvider.overrideWithValue(f.clock),
        cloudEnabledProvider.overrideWithValue(cloud),
        if (cloud) authRepositoryProvider.overrideWithValue(repo),
        if (cloud) authStateProvider.overrideWith((ref) => repo.watchState()),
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

Future<void> _signIn(WidgetTester tester, {String email = 'Ana@Example.com'}) async {
  _go(tester, Routes.userAccount);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Crear cuenta o entrar'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('sign-in-email-field')), email);
  await tester.tap(find.text('Enviarme el código'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('more page hides Cuenta when cloud is disabled', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h.f, FakeAuthRepository(), cloud: false);
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    expect(find.text('Cuenta'), findsNothing);
    await h.dispose();

    final h2 = LoanUiHarness(tester);
    await h2.start();
    await _mount(tester, h2.f, FakeAuthRepository());
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    expect(find.text('Cuenta'), findsOneWidget);
    await h2.dispose();
  });

  testWidgets('request code then verify signs in and shows the email', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _signIn(tester);

    expect(repo.requested, ['ana@example.com']);
    expect(find.text('Escribe el código'), findsOneWidget);
    expect(find.textContaining('ana@example.com'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('sign-in-code-field')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(repo.verified, [('ana@example.com', '123456')]);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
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
    expect(find.text('Cerrar sesión'), findsOneWidget);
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
    // Still usable: retry works once the network is back.
    repo.requestResult = const Ok(null);
    await tester.tap(find.text('Enviarme el código'));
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

  testWidgets('resend is disabled for 60 seconds after sending', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h.f, repo);
    await _signIn(tester);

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
    expect(enabled(), isFalse);
    await tester.pump(const Duration(seconds: 61));
    expect(enabled(), isTrue);
    await h.dispose();
  });

  testWidgets('delete requires typing ELIMINAR and returns to local state', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(
      initial: const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'),
    );
    await _mount(tester, h.f, repo);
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

    repo.deleteResult = const Ok(null);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.deleteCalls, 2);
    expect(find.text('Tus datos están solo en este dispositivo'), findsOneWidget);
    expect(
      find.text('Cuenta eliminada. Tus datos de este dispositivo se conservan.'),
      findsOneWidget,
    );
    await h.dispose();
  });

  testWidgets('sign out keeps local data', (tester) async {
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
    final repo = FakeAuthRepository(
      initial: const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'),
    );
    await _mount(tester, h.f, repo);
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('se conservan'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sign-out-confirm')));
    await tester.pumpAndSettle();

    expect(repo.signOutCalls, 1);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Tus datos están solo en este dispositivo'), findsOneWidget);
    final rows = await h.query(() => h.f.db.select(h.f.db.accounts).get());
    expect(rows.map((a) => a.name), contains('Cartera'));
    _go(tester, Routes.accounts);
    await tester.pumpAndSettle();
    expect(find.text('Cartera'), findsOneWidget);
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

  testWidgets('opening the code route without an email lands on the email page', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h.f, FakeAuthRepository());
    _go(tester, Routes.signInCode);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sign-in-email-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('sign-in-code-field')), findsNothing);
    await h.dispose();
  });

  testWidgets('a signed-in user is redirected away from the sign-in routes', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(
      initial: const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'),
    );
    await _mount(tester, h.f, repo);
    for (final route in [Routes.signInEmail, Routes.signInCode]) {
      _go(tester, route);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign-in-email-field')), findsNothing);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    }
    await h.dispose();
  });

  testWidgets('delete dialog cannot be dismissed while deleting', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(
      initial: const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'),
    )..deleteGate = Completer<void>();
    await _mount(tester, h.f, repo);
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eliminar mi cuenta'));
    await tester.pumpAndSettle();
    // Idle: cancel works.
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
