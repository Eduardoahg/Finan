import 'dart:convert';
import 'dart:io';

import 'package:finan_app/core/supabase/cloud_start.dart';
import 'package:finan_app/core/supabase/supabase_bootstrap.dart';
import 'package:finan_app/core/supabase/supabase_config.dart';
import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/data/supabase_auth_gateway.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

class _Storage extends LocalStorage {
  _Storage(this.value);

  String? value;
  bool broken = false;

  @override
  Future<void> initialize() async {
    if (broken) throw StateError('storage unavailable');
  }

  @override
  Future<bool> hasAccessToken() async => value != null;
  @override
  Future<String?> accessToken() async => value;
  @override
  Future<void> removePersistedSession() async => value = null;
  @override
  Future<void> persistSession(String persistSessionString) async => value = persistSessionString;
}

String _session({required int expiresAt}) {
  String part(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return jsonEncode({
    'access_token': '${part({'alg': 'none'})}.${part({'exp': expiresAt, 'sub': 'user-1'})}.x',
    'token_type': 'bearer',
    'refresh_token': 'r',
    'expires_in': 3600,
    'user': {
      'id': 'user-1',
      'aud': 'authenticated',
      'email': 'a@x.test',
      'created_at': '2026-01-01T00:00:00Z',
      'app_metadata': <String, Object>{},
      'user_metadata': <String, Object>{},
    },
  });
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // Real sockets: the test binding answers every request with a 400, which is
  // a server that refuses, not a device without a connection.
  HttpOverrides.global = null;
  // The SDK creates its preferences store even when nothing uses it.
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/shared_preferences'),
    (_) async => <String, Object>{},
  );

  // Nothing listens on this port: every request fails, as offline.
  const config = SupabaseConfig(url: 'https://127.0.0.1:9', anonKey: 'k');

  tearDown(() => Supabase.instance.dispose());

  for (final (name, expiresAt) in [('valid', 4102444800), ('expired', 1000)]) {
    test('offline with a saved $name session: starts signed in', () async {
      final storage = _Storage(_session(expiresAt: expiresAt));
      expect(await initSupabase(config, storage: storage), CloudStart.ready);
      final auth = GatewayAuthRepository(SupabaseAuthGateway(Supabase.instance.client));
      addTearDown(auth.dispose);
      Matcher signedIn() => isA<AuthSignedIn>().having((s) => s.userId, 'userId', 'user-1');
      expect(auth.current, signedIn());

      // The refresh that fails in the background does not end the session.
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(auth.current, signedIn());
      expect(storage.value, isNotNull);
    });
  }

  test('a start that fails is not "off", and the next try restores the session', () async {
    final storage = _Storage(_session(expiresAt: 4102444800))..broken = true;
    expect(await initSupabase(config, storage: storage), CloudStart.failed);
    storage.broken = false;
    expect(await initSupabase(config, storage: storage), CloudStart.ready);
    expect(Supabase.instance.client.auth.currentUser?.id, 'user-1');
  });
}
