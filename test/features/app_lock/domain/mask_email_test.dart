import 'package:finan_app/features/app_lock/domain/mask_email.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows only the first letter and the domain', () {
    expect(maskEmail('ana@example.com'), 'a•••@example.com');
    expect(maskEmail('a@example.com'), '•••@example.com');
    expect(maskEmail('no-email'), '•••');
  });
}
