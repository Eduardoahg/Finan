import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Finan data must stay out of Android's own copies: the cloud backup and the
/// direct transfer to a new phone.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the app opts out of the system backup', () {
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="false"'));
    expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
  });

  test('the rules exclude every place in both copies', () {
    final rules = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    for (final copy in ['cloud-backup', 'device-transfer']) {
      final section = RegExp('<$copy>(.*?)</$copy>', dotAll: true).firstMatch(rules)?.group(1);
      expect(section, isNotNull, reason: copy);
      for (final domain in ['root', 'file', 'database', 'sharedpref', 'external']) {
        expect(section, contains('<exclude domain="$domain" path="."'), reason: '$copy $domain');
      }
      expect(section, isNot(contains('<include')), reason: copy);
    }
  });
}
