import 'dart:convert';
import 'dart:io';

import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/features/sync/data/supabase_sync_remote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A client of [server] with the session of `user-1`.
Future<SupabaseClient> signedInClient(HttpServer server) async {
  final client = SupabaseClient(
    'http://127.0.0.1:${server.port}',
    'anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  addTearDown(client.dispose);
  String part(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final token = '${part({'alg': 'none'})}.${part({'exp': 4102444800, 'sub': 'user-1'})}.x';
  await client.auth.setInitialSession(
    jsonEncode({
      'access_token': token,
      'token_type': 'bearer',
      'refresh_token': 'r',
      'expires_in': 3600,
      'user': {
        'id': 'user-1',
        'aud': 'authenticated',
        'created_at': '2026-01-01T00:00:00Z',
        'app_metadata': <String, Object>{},
        'user_metadata': <String, Object>{},
      },
    }),
  );
  return client;
}

void main() {
  // No session: RLS would answer "no rows" without an error, so the remote
  // must refuse before asking. The URL is never reached.
  final client = SupabaseClient(
    'http://127.0.0.1:9',
    'anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final remote = SupabaseSyncRemote(client, userId: 'user-1');

  tearDownAll(client.dispose);

  test('every call without the bound session is refused as auth', () async {
    expect(client.auth.currentUser, isNull);
    await expectLater(remote.accountHasData(), throwsA(isA<SyncAuthException>()));
    await expectLater(remote.serverNowMs(), throwsA(isA<SyncAuthException>()));
    await expectLater(
      remote.pull('accounts', since: SyncCursor.start, limit: 10),
      throwsA(isA<SyncAuthException>()),
    );
    await expectLater(
      remote.push('accounts', [
        {'id': 'a'},
      ]),
      throwsA(isA<SyncAuthException>()),
    );
    await expectLater(remote.fetchById('accounts', 'a'), throwsA(isA<SyncAuthException>()));
    await expectLater(
      remote.findByNaturalKey('savings_profiles', {'account_id': 'a'}),
      throwsA(isA<SyncAuthException>()),
    );
  });

  test('a session lost during a row retry is an auth failure, not a refused row', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final signedIn = await signedInClient(server);
    var posts = 0;
    server.listen((request) async {
      await request.drain<void>();
      final isRest = request.uri.path.startsWith('/rest/');
      // The second upsert is the retry of the single row.
      if (isRest && ++posts == 2) await signedIn.auth.signOut();
      request.response
        ..statusCode = isRest ? 403 : 204
        ..headers.contentType = ContentType.json;
      if (isRest) request.response.write('{"code":"42501","message":"rls"}');
      await request.response.close();
    });

    await expectLater(
      SupabaseSyncRemote(signedIn, userId: 'user-1').push('accounts', [
        {'id': 'a'},
      ]),
      throwsA(isA<SyncAuthException>()),
    );
    expect(posts, 2);
  });

  test('a server that never answers is a network failure, not an endless wait', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((_) {}); // Takes the request and stays silent.
    final silent = SupabaseSyncRemote(
      await signedInClient(server),
      userId: 'user-1',
      requestTimeout: const Duration(milliseconds: 200),
    );
    final network = throwsA(isA<SyncNetworkException>());

    await expectLater(silent.serverNowMs(), network);
    await expectLater(silent.pull('accounts', since: SyncCursor.start, limit: 10), network);
    await expectLater(
      silent.push('accounts', [
        {'id': 'a'},
      ]),
      network,
    );
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('a gotrue "user not found" during a request flags the account as gone', () {
    expect(
      syncAuthExceptionFor(
        const AuthApiException(
          'User from sub claim in JWT does not exist',
          statusCode: '403',
          code: 'user_not_found',
        ),
      ).accountGone,
      isTrue,
    );
    expect(
      syncAuthExceptionFor(
        const AuthApiException(
          'Invalid Refresh Token',
          statusCode: '400',
          code: 'refresh_token_not_found',
        ),
      ).accountGone,
      isFalse,
    );
  });
}
