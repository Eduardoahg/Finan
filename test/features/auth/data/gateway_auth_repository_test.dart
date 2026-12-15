import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/auth/data/auth_gateway.dart';
import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_mode.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthRetryableFetchException;

class FakeAuthGateway implements AuthGateway {
  final _users = StreamController<({String email, String userId})?>.broadcast();
  ({String email, String userId})? _current;
  ({String email, String userId})? initialUser;
  bool? lastCreateUser;
  Object? sendError;
  Object? verifyError;
  Object? deleteError;
  Object? signOutError;
  final calls = <String>[];

  @override
  ({String email, String userId})? get currentUser => initialUser ?? _current;

  @override
  Stream<({String email, String userId})?> watchUser() async* {
    yield _current;
    yield* _users.stream;
  }

  void _set(({String email, String userId})? u) {
    _current = u;
    _users.add(u);
  }

  @override
  Future<void> sendOtp(String email, {required bool createUser}) async {
    calls.add('send:$email');
    lastCreateUser = createUser;
    if (sendError != null) throw sendError!;
  }

  @override
  Future<void> verifyOtp(String email, String token) async {
    calls.add('verify:$email:$token');
    if (verifyError != null) throw verifyError!;
    _set((email: email, userId: 'u1'));
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _set(null);
    if (signOutError != null) throw signOutError!;
  }

  @override
  Future<void> callDeleteMyAccount() async {
    calls.add('rpc');
    if (deleteError != null) throw deleteError!;
  }

  @override
  Future<void> signOutLocal() async {
    calls.add('signOutLocal');
    _set(null);
  }

  void emitError(Object e) => _users.addError(e);
}

void main() {
  late FakeAuthGateway gw;
  late GatewayAuthRepository repo;

  setUp(() {
    gw = FakeAuthGateway();
    repo = GatewayAuthRepository(gw);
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
    gw._set((email: '', userId: 'u9'));
    gw.emitError(StateError('boom'));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states, [const AuthState.local()]);
  });

  test('emitting after dispose does not throw', () async {
    final sub = repo.watchState().listen((_) {});
    await Future<void>.delayed(Duration.zero);
    await repo.dispose();
    gw._set((email: 'a@b.co', userId: 'u1'));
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

    test('a refresh refused with user_not_found signs out and announces the user', () async {
      final (states, gone) = await watchBoth();
      gw.emitError(
        const AuthApiException(
          'User from sub claim in JWT does not exist',
          statusCode: '403',
          code: 'user_not_found',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(gone, ['u1']);
      expect(gw.calls, contains('signOutLocal'));
      expect(states.last, const AuthState.local());
    });

    test('the sync engine reporting the account gone does the same, once', () async {
      final (_, gone) = await watchBoth();
      await repo.signOutGoneAccount('u1');
      await repo.signOutGoneAccount('u1');
      await Future<void>.delayed(Duration.zero);
      expect(gone, ['u1']);
    });

    test('a report about another account than the session is ignored', () async {
      final (states, gone) = await watchBoth();
      await repo.signOutGoneAccount('someone-else');
      await Future<void>.delayed(Duration.zero);
      expect(gone, isEmpty);
      expect(states.last, isA<AuthSignedIn>());
    });

    test('network and other auth errors never mean the account is gone', () async {
      final (states, gone) = await watchBoth();
      for (final e in <Object>[
        const GatewayNetworkException(),
        AuthRetryableFetchException(message: 'x'),
        const AuthApiException('Invalid Refresh Token', statusCode: '400', code: 'refresh_token_not_found'),
        const AuthApiException('forbidden', statusCode: '403'),
        TimeoutException('x'),
      ]) {
        gw.emitError(e);
      }
      await Future<void>.delayed(Duration.zero);
      expect(gone, isEmpty);
      expect(gw.calls, isNot(contains('signOutLocal')));
      expect(states.last, isA<AuthSignedIn>());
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
}
