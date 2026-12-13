import 'dart:async';
import 'dart:io';

import 'package:finan_app/features/auth/data/auth_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthRetryableFetchException, PostgrestException;

void main() {
  test('passes the value through', () async {
    expect(await guardNetwork(() async => 7), 7);
  });

  test('AuthException (incl. retryable) and PostgrestException pass through', () async {
    await expectLater(
      guardNetwork<void>(() async => throw AuthRetryableFetchException()),
      throwsA(isA<AuthRetryableFetchException>()),
    );
    await expectLater(
      guardNetwork<void>(() async => throw const AuthApiException('x', statusCode: '403')),
      throwsA(isA<AuthApiException>()),
    );
    await expectLater(
      guardNetwork<void>(() async => throw const PostgrestException(message: 'x')),
      throwsA(isA<PostgrestException>()),
    );
  });

  test('transport errors become GatewayNetworkException', () async {
    await expectLater(
      guardNetwork<void>(() async => throw const SocketException('down')),
      throwsA(isA<GatewayNetworkException>()),
    );
    await expectLater(
      guardNetwork<void>(() async => throw StateError('anything else')),
      throwsA(isA<GatewayNetworkException>()),
    );
  });

  test('a call that never completes times out as GatewayNetworkException', () async {
    await expectLater(
      guardNetwork<void>(
        () => Completer<void>().future,
        timeout: const Duration(milliseconds: 20),
      ),
      throwsA(isA<GatewayNetworkException>()),
    );
  });
}
