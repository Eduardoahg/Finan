import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/feedback/domain/bug_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trims the message and accepts 10 characters', () {
    expect(validateBugReportMessage('  0123456789  ').valueOrNull, '0123456789');
  });

  test('rejects fewer than 10 characters after trimming', () {
    final result = validateBugReportMessage('   corto   ');
    expect(result, isA<Err<String>>());
    final failure = (result as Err<String>).failure as ValidationFailure;
    expect(failure.fieldErrors.keys, [kBugReportMessageField]);
  });

  test('accepts 2000 characters and rejects 2001', () {
    expect(validateBugReportMessage('a' * 2000).isOk, isTrue);
    expect(validateBugReportMessage('a' * 2001).isOk, isFalse);
  });
}
