import 'dart:io';

import 'package:finan_app/core/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('is the version of pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, appVersion);
  });
}
