import 'dart:convert';
import 'dart:io';

import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/data/supabase_auth_gateway.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

/// The gateway over the real SDK, against a local auth server.
void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseAuthGateway gateway;
  late List<String> requests;

  /// Answers per path: status and body.
  late Map<String, (int, Map<String, Object?>)> answers;

  setUp(() async {
    requests = [];
    answers = {};
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final path = request.uri.path.split('/').last;
      requests.add(path);
      final (status, body) = answers[path] ?? (200, <String, Object?>{});
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'anon-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    gateway = SupabaseAuthGateway(client);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  String session(String userId) {
    String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    final exp = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
    return jsonEncode({
      'access_token':
          '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': userId, 'exp': exp})}.${part('s')}',
      'refresh_token': 'refresh-$userId',
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': {
        'id': userId,
        'aud': 'authenticated',
        'email': '$userId@x.test',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    });
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 300));

  const refused = (
    400,
    <String, Object?>{'error_code': 'refresh_token_not_found', 'msg': 'Invalid Refresh Token'},
  );
  const gone = (
    403,
    <String, Object?>{
      'error_code': 'user_not_found',
      'msg': 'User from sub claim in JWT does not exist',
    },
  );

  test('watchUser survives an error event of the auth stream', () async {
    await client.auth.recoverSession(session('u1'));
    final users = <String?>[];
    final errors = <Object>[];
    final sub = gateway.watchUser().listen((u) => users.add(u?.userId), onError: errors.add);
    addTearDown(sub.cancel);
    await settle();
    expect(users.last, 'u1');

    // The SDK reports an unreadable session as an error event.
    await expectLater(client.auth.recoverSession('{}'), throwsA(anything));
    await settle();
    expect(errors, hasLength(1));

    await client.auth.signOut();
    await settle();
    expect(users.last, isNull);
    await client.auth.recoverSession(session('u2'));
    await settle();
    expect(users.last, 'u2');
  });

  test('a refused refresh of a deleted user announces the account as gone', () async {
    await client.auth.recoverSession(session('u1'));
    final repo = GatewayAuthRepository(gateway);
    final states = <AuthState>[];
    final announced = <String>[];
    final a = repo.watchState().listen(states.add);
    final b = repo.watchAccountGone().listen(announced.add);
    addTearDown(a.cancel);
    addTearDown(b.cancel);
    addTearDown(repo.dispose);
    await settle();
    expect(states.last, isA<AuthSignedIn>());

    answers = {'token': refused, 'user': gone};
    await expectLater(client.auth.refreshSession(), throwsA(isA<AuthException>()));
    await settle();
    expect(requests, ['token', 'user']);
    expect(states.last, const AuthState.local());
    expect(announced, ['u1']);
  });

  test('a refused refresh alone, or an expired token, announces nothing', () async {
    final repo = GatewayAuthRepository(gateway);
    final announced = <String>[];
    final a = repo.watchState().listen((_) {});
    final b = repo.watchAccountGone().listen(announced.add);
    addTearDown(a.cancel);
    addTearDown(b.cancel);
    addTearDown(repo.dispose);
    for (final answer in const [
      (403, <String, Object?>{'error_code': 'bad_jwt', 'msg': 'token is expired'}),
      (403, <String, Object?>{'error_code': 'session_not_found', 'msg': 'x'}),
      (503, <String, Object?>{'msg': 'x'}),
    ]) {
      requests.clear();
      await client.auth.recoverSession(session('u1'));
      await settle();
      answers = {'token': refused, 'user': answer};
      await expectLater(client.auth.refreshSession(), throwsA(isA<AuthException>()));
      await settle();
      expect(requests, ['token', 'user']);
      expect(announced, isEmpty);
    }
  });

  test('checkUser asks nothing about another user or after a chosen sign-out', () async {
    await client.auth.recoverSession(session('u1'));
    final sub = gateway.watchUser().listen((_) {});
    addTearDown(sub.cancel);
    await settle();
    answers = {'user': gone};
    await gateway.checkUser('u2');
    await expectLater(gateway.checkUser('u1'), throwsA(isA<AuthException>()));
    await gateway.signOutLocal();
    await settle();
    requests.clear();
    await gateway.checkUser('u1');
    expect(requests, isEmpty);
  });
}
