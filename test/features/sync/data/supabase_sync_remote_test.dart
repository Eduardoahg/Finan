import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/features/sync/data/supabase_sync_remote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  test('a gotrue "user not found" during a request flags the account as gone', () {
    expect(
      syncAuthExceptionFor(
        const AuthApiException('User from sub claim in JWT does not exist', statusCode: '403', code: 'user_not_found'),
      ).accountGone,
      isTrue,
    );
    expect(
      syncAuthExceptionFor(
        const AuthApiException('Invalid Refresh Token', statusCode: '400', code: 'refresh_token_not_found'),
      ).accountGone,
      isFalse,
    );
  });
}
