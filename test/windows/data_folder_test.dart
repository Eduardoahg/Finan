import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // path_provider and flutter_secure_storage build the data folder from these
  // two values (%APPDATA%\com.finanapp\finan_app): with others, the app opens
  // empty and the user's data stays behind.
  test('the Windows data folder never moves', () {
    final rc = File('windows/runner/Runner.rc').readAsStringSync();
    expect(rc, contains(r'VALUE "CompanyName", "com.finanapp" "\0"'));
    expect(rc, contains(r'VALUE "ProductName", "finan_app" "\0"'));
    expect(rc, contains(r'VALUE "FileDescription", "Finan" "\0"'));
  });
}
