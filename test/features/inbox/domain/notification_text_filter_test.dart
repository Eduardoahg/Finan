import 'dart:convert';
import 'dart:io';

import 'package:finan_app/features/inbox/domain/notification_text_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final raw = File('test/features/inbox/fixtures/notification_filter_cases.json')
      .readAsStringSync();
  final cases = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();

  for (final c in cases) {
    final text = c['text'] as String;
    test('case: $text', () {
      expect(NotificationTextFilter.looksLikeVerificationCode(text), c['otp'], reason: 'otp');
      expect(NotificationTextFilter.maskLongNumbers(text), c['masked'], reason: 'masked');
      expect(NotificationTextFilter.hasMoneyHint(text), c['moneyHint'], reason: 'moneyHint');
    });
  }

  test('prepare cuts to maxChars', () {
    expect(NotificationTextFilter.prepare('a' * 2500).length, 2000);
  });

  test('prepare cuts then masks', () {
    expect(NotificationTextFilter.prepare('x 4111111111111111'), 'x ••••1111');
  });
}
