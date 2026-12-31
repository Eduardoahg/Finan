import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/auth/data/auth_gateway.dart';
import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_mode.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthException, AuthRetryableFetchException;

import '../fake_auth_gateway.dart';

void main() {
  late FakeAuthGateway gw;
  late GatewayAuthRepository repo;
  late DateTime now;

  setUp(() {
    gw = FakeAuthGateway();
    now = DateTime.utc(2026, 12, 31, 12);
    repo = GatewayAuthRepository(gw, now: () => now);
  });
  tearDown(() => repo.dispose());

  test('invalid email returns ValidationFailure without calling the gateway', () async {
    final r = await repo.requestCode('nope', mode: AuthMode.signUp);
    expect(r, isA<Err<void>>());
    final f = (r as Err<void>).failure;
    expect(f, isA<ValidationFailure>());
    expect((f as ValidationFailure).fieldErrors.keys, contains('email'));
    final v = await repo.verifyCode('a@b.co', '12a');
    expect(((v as Err<void>).failure as ValidationFailure).fieldErrors.keys, contains('code'));
    expect(gw.calls, isEmpty);
  });

  test('requestCode normalizes the email before sending', () async {
    final r = await repo.requestCode('  Ana@Example.com ', mode: AuthMode.signUp);
    expect(r.isOk, isTrue);
    expect(gw.calls, ['send:ana@example.com']);
  });

  test('requestCode maps no network to NetworkFailure', () async {
    gw.sendError = TimeoutException('x');
    final r = await repo.requestCode('a@b.co', mode: AuthMode.signUp);
    expect((r as Err<void>).failure, isA<NetworkFailure>());
    gw.sendError = AuthRetryableFetchException();
    final r2 = await repo.requestCode('a@b.co', mode: AuthMode.signUp);
    expect((r2 as Err<void>).failure, isA<NetworkFailure>());
  });

  test('a 5xx answer is a server error, not "no connection"', () async {
    // gotrue reports any status >= 500 as AuthRetryableFetchException with a
    // status code (e.g. a 500 from a misconfigured SMTP).
    gw.sendError = AuthRetryableFetchException(message: 'Error sending', statusCode: '500');
    final f = ((await repo.requestCode('a@b.co', mode: AuthMode.signUp)) as Err<void>).failure;
    expect(f, isA<AuthFailure>());
    expect(f.message, 'El servidor tuvo un problema. Inténtalo más tarde');
    gw.verifyError = AuthRetryableFetchException(message: 'x', statusCode: '503');
    final g = ((await repo.verifyCode('a@b.co', '123456')) as Err<void>).failure;
    expect(g.message, 'El servidor tuvo un problema. Inténtalo más tarde');
  });

  test('signOut with a 5xx retryable error fails instead of counting as offline', () async {
    gw.signOutError = AuthRetryableFetchException(message: 'x', statusCode: '502');
    expect(await repo.signOut(), isA<Err<void>>());
  });

  test('requestCode maps 429 to RateLimitFailure', () async {
    gw.sendError = const AuthApiException('slow down', statusCode: '429');
    expect(((await repo.requestCode('a@b.co', mode: AuthMode.signUp)) as Err<void>).failure, isA<RateLimitFailure>());
    gw.sendError = const AuthApiException('slow down', code: 'over_email_send_rate_limit');
    expect(((await repo.requestCode('a@b.co', mode: AuthMode.signUp)) as Err<void>).failure, isA<RateLimitFailure>());
  });

  group('the wait between codes', () {
    Future<Result<void>> ask([String email = 'a@b.co']) =>
        repo.requestCode(email, mode: AuthMode.signIn);
    const tooSoon = AuthApiException(
      'For security purposes, you can only request this after 25 seconds.',
      statusCode: '429',
      code: 'over_email_send_rate_limit',
    );

    test('asking again within the minute keeps the code already sent', () async {
      await ask();
      now = now.add(const Duration(seconds: 20));
      expect((await ask(' A@b.co ')).isOk, isTrue);
      expect(gw.calls, ['send:a@b.co']);
      expect(repo.codeWait('a@b.co'), const Duration(seconds: 40));
    });

    test('after the minute another code is sent', () async {
      await ask();
      now = now.add(const Duration(seconds: 60));
      expect(repo.codeWait('a@b.co'), Duration.zero);
      await ask();
      expect(gw.calls, ['send:a@b.co', 'send:a@b.co']);
      expect(repo.codeWait('a@b.co'), const Duration(seconds: 60));
    });

    test('another email does not wait', () async {
      await ask();
      expect(repo.codeWait('c@d.co'), Duration.zero);
      await ask('c@d.co');
      expect(gw.calls, ['send:a@b.co', 'send:c@d.co']);
    });

    test('a clock moved back does not lengthen the wait', () async {
      await ask();
      now = now.subtract(const Duration(hours: 1));
      expect(repo.codeWait('a@b.co'), Duration.zero);
    });

    test('a used code is not offered again: it says how long to wait', () async {
      await ask();
      await repo.verifyCode('a@b.co', '123456');
      await repo.signOut();
      now = now.add(const Duration(seconds: 20));
      final failure = ((await ask()) as Err<void>).failure;
      expect(failure, isA<RateLimitFailure>());
      expect(failure.message, 'Espera 40 s para pedir otro código');
    });

    test('the server remembering a code this app forgot leads to that code', () async {
      gw.sendError = tooSoon;
      expect((await ask()).isOk, isTrue);
      expect(repo.codeWait('a@b.co'), const Duration(seconds: 25));
      expect(repo.current, const AuthState.codeSent('a@b.co'));
    });

    test('the server still counting after a used code says how long to wait', () async {
      await ask();
      await repo.verifyCode('a@b.co', '123456');
      await repo.signOut();
      now = now.add(const Duration(seconds: 61));
      gw.sendError = tooSoon;
      final failure = ((await ask()) as Err<void>).failure;
      expect(failure.message, 'Espera 25 s para pedir otro código');
    });
  });

  test('verifyCode maps invalid token to AuthFailure', () async {
    gw.verifyError = const AuthApiException('expired', statusCode: '403', code: 'otp_expired');
    final r = await repo.verifyCode('a@b.co', '123 456');
    final f = (r as Err<void>).failure;
    expect(f, isA<AuthFailure>());
    expect(f.message, 'El código no es válido o venció');
    expect(gw.calls, ['verify:a@b.co:123456']);
  });

  test('GatewayNetworkException maps to NetworkFailure on every call', () async {
    gw.sendError = const GatewayNetworkException();
    gw.verifyError = const GatewayNetworkException();
    gw.deleteError = const GatewayNetworkException();
    expect(((await repo.requestCode('a@b.co', mode: AuthMode.signUp)) as Err<void>).failure, isA<NetworkFailure>());
    expect(
      ((await repo.verifyCode('a@b.co', '123456')) as Err<void>).failure,
      isA<NetworkFailure>(),
    );
    expect(((await repo.deleteAccount()) as Err<void>).failure, isA<NetworkFailure>());
  });

  test('verifyCode: 500 and unknown errors are a generic AuthFailure', () async {
    gw.verifyError = const AuthApiException('boom', statusCode: '500');
    var f = ((await repo.verifyCode('a@b.co', '123456')) as Err<void>).failure;
    expect(f, isA<AuthFailure>());
    expect(f.message, isNot('El código no es válido o venció'));
    gw.verifyError = StateError('x');
    f = ((await repo.verifyCode('a@b.co', '123456')) as Err<void>).failure;
    expect(f, isA<AuthFailure>());
    expect(f.message, isNot('El código no es válido o venció'));
  });

  test('verifyCode: invalid-code markers by code or status', () async {
    for (final e in const [
      AuthApiException('x', code: 'otp_expired'),
      AuthApiException('x', code: 'validation_failed'),
      AuthApiException('x', statusCode: '422'),
      AuthApiException('x', statusCode: '400'),
    ]) {
      gw.verifyError = e;
      final f = ((await repo.verifyCode('a@b.co', '123456')) as Err<void>).failure;
      expect(f.message, 'El código no es válido o venció');
    }
  });

  test('watchState returns to local after signOut and de-duplicates', () async {
    final states = <AuthState>[];
    final sub = repo.watchState().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    await repo.verifyCode('a@b.co', '123456');
    await Future<void>.delayed(Duration.zero);
    await repo.signOut();
    await Future<void>.delayed(Duration.zero);
    await repo.signOut(); // no session: must not emit a duplicate
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states, [
      const AuthState.local(),
      const AuthState.signedIn(email: 'a@b.co', userId: 'u1'),
      const AuthState.local(),
    ]);
  });

  test('offline signOut (session cleared, revoke fails) still succeeds', () async {
    final states = <AuthState>[];
    final sub = repo.watchState().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    await repo.verifyCode('a@b.co', '123456');
    await Future<void>.delayed(Duration.zero);
    for (final e in <Object>[
      const GatewayNetworkException(),
      AuthRetryableFetchException(message: 'x'),
      TimeoutException('x'),
    ]) {
      gw.signOutError = e;
      expect(await repo.signOut(), isA<Ok<void>>());
    }
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states.last, const AuthState.local());
  });

  test('signOut with a server error other than network still fails', () async {
    gw.signOutError = const AuthApiException('x', statusCode: '500');
    expect(await repo.signOut(), isA<Err<void>>());
  });

  test('signOut with no session still reports local', () async {
    final states = <AuthState>[];
    final sub = repo.watchState().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    await repo.requestCode('a@b.co', mode: AuthMode.signUp);
    await Future<void>.delayed(Duration.zero);
    await repo.signOut();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states.last, const AuthState.local());
  });

  test('a user with an empty email is treated as local; stream errors are ignored', () async {
    final states = <AuthState>[];
    final sub = repo.watchState().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    gw.setUser((email: '', userId: 'u9'));
    gw.emitError(StateError('boom'));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states, [const AuthState.local()]);
  });

  test('emitting after dispose does not throw', () async {
    final sub = repo.watchState().listen((_) {});
    await Future<void>.delayed(Duration.zero);
    await repo.dispose();
    gw.setUser((email: 'a@b.co', userId: 'u1'));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
  });

  test('watchState emits local then signedIn after verify', () async {
    final states = <AuthState>[];
    final sub = repo.watchState().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    await repo.requestCode('a@b.co', mode: AuthMode.signUp);
    await repo.verifyCode('a@b.co', '123456');
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states.first, const AuthState.local());
    expect(states, contains(const AuthState.codeSent('a@b.co')));
    expect(states.last, const AuthState.signedIn(email: 'a@b.co', userId: 'u1'));
  });

  group('account gone', () {
    Future<(List<AuthState>, List<String>)> watchBoth() async {
      final states = <AuthState>[];
      final gone = <String>[];
      final a = repo.watchState().listen(states.add);
      final b = repo.watchAccountGone().listen(gone.add);
      addTearDown(a.cancel);
      addTearDown(b.cancel);
      await Future<void>.delayed(Duration.zero);
      await repo.verifyCode('a@b.co', '123456');
      await Future<void>.delayed(Duration.zero);
      return (states, gone);
    }

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

    void refuseRefresh([AuthException e = userNotFound]) =>
        expect(() => gw.failRefresh(e), throwsA(same(e)));

    test('a session dropped by the auto-refresh is checked, and a deleted user announced', () async {
      final (states, gone) = await watchBoth();
      gw.checkError = userNotFound;
      // A deleted user has no refresh tokens left: the refusal itself is
      // ambiguous and only the check tells.
      refuseRefresh(
        const AuthApiException('x', statusCode: '400', code: 'refresh_token_not_found'),
      );
      await settle();
      expect(gone, ['u1']);
      expect(states.last, const AuthState.local());
    });

    test('a dropped session whose user exists, or unknown, keeps the data', () async {
      final (states, gone) = await watchBoth();
      for (final answer in <Object?>[
        null,
        const GatewayNetworkException(),
        AuthRetryableFetchException(message: 'x'),
        const AuthApiException('expired', statusCode: '403', code: 'bad_jwt'),
        const AuthApiException('x', statusCode: '403', code: 'session_not_found'),
        const AuthApiException('x', statusCode: '400', code: 'refresh_token_not_found'),
      ]) {
        gw
          ..setUser((email: 'a@b.co', userId: 'u1'))
          ..checkError = answer;
        gw.checks.clear();
        refuseRefresh(
          const AuthApiException('x', statusCode: '400', code: 'refresh_token_not_found'),
        );
        await settle();
        expect(gw.checks, ['u1'], reason: '$answer');
        expect(gone, isEmpty, reason: '$answer');
        expect(states.last, const AuthState.local());
      }
    });

    test('sync reports it after the SDK already dropped the session', () async {
      final (states, gone) = await watchBoth();
      refuseRefresh();
      await settle();
      expect(gone, isEmpty);
      await repo.signOutGoneAccount('u1');
      await repo.signOutGoneAccount('u1');
      await settle();
      expect(gone, ['u1'], reason: 'announced once');
      expect(states.last, const AuthState.local());
    });

    test('a report while the session is still held signs out, once', () async {
      final (_, gone) = await watchBoth();
      await repo.signOutGoneAccount('u1');
      await repo.signOutGoneAccount('u1');
      await settle();
      expect(gone, ['u1']);
      expect(gw.calls.where((c) => c == 'signOutLocal'), hasLength(1));
    });

    test('a late report about account A never touches account B', () async {
      final (states, gone) = await watchBoth();
      gw
        ..checkGate = Completer<void>()
        ..checkError = userNotFound;
      refuseRefresh();
      await settle();
      gw.setUser((email: 'b@b.co', userId: 'u2'));
      await settle();
      gw.checkGate!.complete(); // the answer about u1
      await repo.signOutGoneAccount('u1'); // and the one from sync
      await settle();
      expect(gone, isEmpty);
      expect(gw.calls, isNot(contains('signOutLocal')));
      expect(states.last, const AuthState.signedIn(email: 'b@b.co', userId: 'u2'));

      // Nor once B signed out: the last session is B's.
      await repo.signOut();
      await repo.signOutGoneAccount('u1');
      await settle();
      expect(gone, isEmpty);
    });

    test('someone signing in while the gone account signs out stays signed in', () async {
      final (states, gone) = await watchBoth();
      gw.signOutLocalGate = Completer<void>();
      final report = repo.signOutGoneAccount('u1');
      gw.setUser((email: 'b@b.co', userId: 'u2'));
      gw.signOutLocalGate!.complete();
      await report;
      await settle();
      expect(gone, ['u1']);
      expect(states.last, const AuthState.signedIn(email: 'b@b.co', userId: 'u2'));
    });

    test('a report about another account than the session is ignored', () async {
      final (states, gone) = await watchBoth();
      await repo.signOutGoneAccount('someone-else');
      await settle();
      expect(gone, isEmpty);
      expect(states.last, isA<AuthSignedIn>());
    });

    test('transient refresh errors keep the session and the data', () async {
      final (states, gone) = await watchBoth();
      for (final e in [
        AuthRetryableFetchException(message: 'x'),
        AuthRetryableFetchException(message: 'x', statusCode: '503'),
      ]) {
        refuseRefresh(e);
      }
      gw.emitError(TimeoutException('x'));
      await settle();
      expect(gone, isEmpty);
      expect(gw.checks, isEmpty);
      expect(states.last, isA<AuthSignedIn>());
    });

    test('signing out on purpose asks the server nothing', () async {
      final (_, gone) = await watchBoth();
      gw.checkError = userNotFound;
      await repo.signOut();
      await settle();
      expect(gw.checks, isEmpty);
      expect(gone, isEmpty);
    });
  });

  test('deleteAccount calls rpc then signs out', () async {
    final r = await repo.deleteAccount();
    expect(r.isOk, isTrue);
    expect(gw.calls, ['rpc', 'signOutLocal']);
  });

  test('deleteAccount failure maps and does not sign out', () async {
    gw.deleteError = const AuthApiException('boom', statusCode: '500');
    final r = await repo.deleteAccount();
    expect((r as Err<void>).failure, isA<AuthFailure>());
    expect(gw.calls, ['rpc']);
    expect(gw.calls, isNot(contains('signOutLocal')));
    gw.deleteError = TimeoutException('x');
    expect(((await repo.deleteAccount()) as Err<void>).failure, isA<NetworkFailure>());
  });

  group('mode and synchronous state', () {
    test('current reflects stored session before any listener', () async {
      expect(repo.current, const AuthState.local());
      gw.initialUser = (email: 'a@b.co', userId: 'u1');
      final r = GatewayAuthRepository(gw);
      expect(r.current, const AuthState.signedIn(email: 'a@b.co', userId: 'u1'));
      await r.dispose();
    });

    test('requestCode signIn sends createUser false', () async {
      await repo.requestCode('a@b.co', mode: AuthMode.signIn);
      expect(gw.lastCreateUser, isFalse);
    });

    test('requestCode signUp sends createUser true', () async {
      await repo.requestCode('a@b.co', mode: AuthMode.signUp);
      expect(gw.lastCreateUser, isTrue);
    });

    test('signIn with unknown email maps to AccountNotFoundFailure', () async {
      gw.sendError = const AuthApiException(
        'Signups not allowed for otp',
        statusCode: '422',
        code: 'otp_disabled',
      );
      final r = await repo.requestCode('a@b.co', mode: AuthMode.signIn);
      expect((r as Err<void>).failure, isA<AccountNotFoundFailure>());
      final r2 = await repo.requestCode('a@b.co', mode: AuthMode.signUp);
      expect((r2 as Err<void>).failure, isA<AuthFailure>());
    });

    test('signIn maps only code otp_disabled to AccountNotFoundFailure', () async {
      gw.sendError = const AuthApiException('whatever', code: 'otp_disabled');
      final r = await repo.requestCode('a@b.co', mode: AuthMode.signIn);
      expect((r as Err<void>).failure, isA<AccountNotFoundFailure>());
    });

    test('signIn maps the signups-not-allowed message case-insensitively', () async {
      gw.sendError = const AuthApiException('signups not allowed for otp', code: 'other');
      final r = await repo.requestCode('a@b.co', mode: AuthMode.signIn);
      expect((r as Err<void>).failure, isA<AccountNotFoundFailure>());
    });

    test('current is signedIn right after verifyCode, before any stream event', () async {
      await repo.requestCode('a@b.co', mode: AuthMode.signIn);
      expect(repo.current, const AuthState.codeSent('a@b.co'));
      await repo.verifyCode('a@b.co', '123456');
      expect(repo.current, const AuthState.signedIn(email: 'a@b.co', userId: 'u1'));
    });

    test('current is codeSent after requestCode succeeds', () async {
      await repo.requestCode('a@b.co', mode: AuthMode.signIn);
      expect(repo.current, const AuthState.codeSent('a@b.co'));
    });
  });

  group('identity of the signed-in account', () {
    late List<AuthState> states;
    setUp(() async {
      gw.setUser((email: 'ana@example.com', userId: 'u1'));
      states = [];
      final sub = repo.watchState().listen(states.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      states.clear();
    });

    test('sends the code to its email, creates nobody and changes no state', () async {
      expect((await repo.requestIdentityCode()).isOk, isTrue);
      expect(gw.calls, ['send:ana@example.com']);
      expect(gw.lastCreateUser, isFalse);
      expect((await repo.confirmIdentity('123 456')).isOk, isTrue);
      expect(gw.calls.last, 'verify:ana@example.com:123456');
      await pumpEventQueue();
      expect(states, isEmpty);
      expect(repo.current, const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'));
    });

    test('a session of another user afterwards is refused', () async {
      gw.setUser((email: 'ana@example.com', userId: 'u2'));
      // The fake signs in as u1.
      expect(((await repo.confirmIdentity('123456')) as Err<void>).failure, isA<AuthFailure>());
    });

    test('reports a bad code, a wrong one and no connection', () async {
      expect(
        ((await repo.confirmIdentity('12')) as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      gw.verifyError = const AuthApiException('expired', statusCode: '403', code: 'otp_expired');
      expect(
        ((await repo.confirmIdentity('123456')) as Err<void>).failure.message,
        'El código no es válido o venció',
      );
      gw.sendError = TimeoutException('x');
      expect(((await repo.requestIdentityCode()) as Err<void>).failure, isA<NetworkFailure>());
    });
  });

  test('without a session there is no identity to confirm', () async {
    expect((await repo.requestIdentityCode()).isOk, isFalse);
    expect((await repo.confirmIdentity('123456')).isOk, isFalse);
    expect(gw.calls, isEmpty);
  });
}
