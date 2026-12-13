import 'package:finan_app/features/auth/domain/auth_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizeOtp accepts "123 456" and "123-456"', () {
    expect(normalizeOtp('123 456'), '123456');
    expect(normalizeOtp('123-456'), '123456');
    expect(normalizeOtp(' 123456 '), '123456');
  });

  test('normalizeOtp rejects "12345a" and "1234567"', () {
    expect(normalizeOtp('12345a'), isNull);
    expect(normalizeOtp('1234567'), isNull);
    expect(normalizeOtp('12345'), isNull);
    expect(normalizeOtp(''), isNull);
  });

  test('normalizeEmail trims and lowercases', () {
    expect(normalizeEmail('  Ana@Example.COM '), 'ana@example.com');
  });

  test('normalizeEmail rejects malformed input', () {
    expect(normalizeEmail('ana'), isNull);
    expect(normalizeEmail('ana@'), isNull);
    expect(normalizeEmail('ana@example'), isNull);
    expect(normalizeEmail('a b@example.com'), isNull);
    expect(normalizeEmail(''), isNull);
  });

  test('normalizeOtp strips unicode dashes', () {
    expect(normalizeOtp('123\u2013456'), '123456');
    expect(normalizeOtp('123\u2212456'), '123456');
    expect(normalizeOtp('123\u2011456'), '123456');
  });

  test('normalizeEmail rejects addresses over 254 chars', () {
    final long = '${'a' * 250}@b.co';
    expect(normalizeEmail(long), isNull);
    expect(normalizeEmail('${'a' * 64}@b.co'), isNotNull);
  });
}
