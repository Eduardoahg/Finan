import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/auth/data/auth_gateway.dart';
import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthApiException, AuthRetryableFetchException;

class FakeAuthGateway implements AuthGateway {
  final _users = StreamController<({String email, String userId})?>.broadcast();
  ({String email, String userId})? _current;
  Object? sendError;
  Object? verifyError;
  Object? deleteError;
  final calls = <String>[];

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
  Future<void> sendOtp(String email) async {
    calls.add('send:$email');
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
  }

  @override
  Future<void> callDeleteMyAccount() async {
    calls.add('rpc');
    if (deleteError != null) throw deleteError!;
    calls.add('signOut');
    _set(null);
  }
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
    final r = await repo.requestCode('nope');
    expect(r, isA<Err<void>>());
    final f = (r as Err<void>).failure;
    expect(f, isA<ValidationFailure>());
    expect((f as ValidationFailure).fieldErrors.keys, contains('email'));
    final v = await repo.verifyCode('a@b.co', '12a');
    expect(((v as Err<void>).failure as ValidationFailure).fieldErrors.keys, contains('code'));
    expect(gw.calls, isEmpty);
  });

  test('requestCode normalizes the email before sending', () async {
    final r = await repo.requestCode('  Ana@Example.com ');
    expect(r.isOk, isTrue);
    expect(gw.calls, ['send:ana@example.com']);
  });

  test('requestCode maps no network to NetworkFailure', () async {
    gw.sendError = TimeoutException('x');
    final r = await repo.requestCode('a@b.co');
    expect((r as Err<void>).failure, isA<NetworkFailure>());
    gw.sendError = AuthRetryableFetchException();
    final r2 = await repo.requestCode('a@b.co');
    expect((r2 as Err<void>).failure, isA<NetworkFailure>());
  });

  test('requestCode maps 429 to RateLimitFailure', () async {
    gw.sendError = const AuthApiException('slow down', statusCode: '429', code: 'over_email_send_rate_limit');
    final r = await repo.requestCode('a@b.co');
    expect((r as Err<void>).failure, isA<RateLimitFailure>());
  });

  test('verifyCode maps invalid token to AuthFailure', () async {
    gw.verifyError = const AuthApiException('expired', statusCode: '403', code: 'otp_expired');
    final r = await repo.verifyCode('a@b.co', '123 456');
    final f = (r as Err<void>).failure;
    expect(f, isA<AuthFailure>());
    expect(f.message, 'El código no es válido o venció');
    expect(gw.calls, ['verify:a@b.co:123456']);
  });

  test('watchState emits local then signedIn after verify', () async {
    final states = <AuthState>[];
    final sub = repo.watchState().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    await repo.requestCode('a@b.co');
    await repo.verifyCode('a@b.co', '123456');
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states.first, const AuthState.local());
    expect(states, contains(const AuthState.codeSent('a@b.co')));
    expect(states.last, const AuthState.signedIn(email: 'a@b.co', userId: 'u1'));
  });

  test('deleteAccount calls rpc then signs out', () async {
    final r = await repo.deleteAccount();
    expect(r.isOk, isTrue);
    expect(gw.calls, ['rpc', 'signOut']);
  });

  test('deleteAccount failure maps and does not sign out', () async {
    gw.deleteError = const AuthApiException('boom', statusCode: '500');
    final r = await repo.deleteAccount();
    expect((r as Err<void>).failure, isA<AuthFailure>());
    expect(gw.calls, ['rpc']);
    gw.deleteError = TimeoutException('x');
    expect(((await repo.deleteAccount()) as Err<void>).failure, isA<NetworkFailure>());
  });
}
