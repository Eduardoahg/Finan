import 'package:finan_app/core/sync/remote_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('row-level codes are permanent', () {
    for (final code in [
      '22001',
      '22P02',
      '23502',
      '23503',
      '23514',
      '42501',
      '42703',
      'PGRST100',
      'PGRST204',
    ]) {
      expect(classifyRemoteError(code), RemoteErrorClass.rejected, reason: code);
    }
  });

  test('23505 is a duplicate key', () {
    expect(classifyRemoteError('23505'), RemoteErrorClass.duplicateKey);
  });

  test('session codes are auth', () {
    for (final code in ['PGRST301', 'PGRST302', 'PGRST303', '401']) {
      expect(classifyRemoteError(code), RemoteErrorClass.auth, reason: code);
    }
  });

  test('transient and unknown codes are retried, never rejected', () {
    for (final code in [
      'PGRST000',
      'PGRST001',
      'PGRST002',
      '503',
      '500',
      '429',
      '408',
      '57014',
      '53300',
      '40001',
      '40P01',
      '57P01',
      '08006',
      'PGRST999',
      'weird',
      '',
    ]) {
      expect(classifyRemoteError(code), RemoteErrorClass.network, reason: code);
    }
    expect(classifyRemoteError(null), RemoteErrorClass.network);
  });

  group('isAccountGoneError', () {
    test('user_not_found or the 403 "sub claim" answer means the account is gone', () {
      expect(isAccountGoneError(code: 'user_not_found'), isTrue);
      expect(
        isAccountGoneError(
          statusCode: '403',
          message: 'User from sub claim in JWT does not exist',
        ),
        isTrue,
      );
    });

    test('other auth answers and network failures never do', () {
      expect(isAccountGoneError(code: 'refresh_token_not_found', statusCode: '400'), isFalse);
      expect(isAccountGoneError(statusCode: '403', message: 'forbidden'), isFalse);
      expect(isAccountGoneError(statusCode: '401'), isFalse);
      expect(isAccountGoneError(), isFalse);
      // The message alone, without the 403, is not trusted.
      expect(isAccountGoneError(message: 'User from sub claim in JWT does not exist'), isFalse);
    });
  });
}
