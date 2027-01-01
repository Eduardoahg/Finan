import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Headers Cloudflare Pages sends with the published site (`web/_headers`).
void main() {
  final lines = File('web/_headers').readAsLinesSync();
  final headers = {
    for (final line in lines.skip(1).where((l) => l.contains(':')))
      line.split(':').first.trim().toLowerCase(): line.substring(line.indexOf(':') + 1).trim(),
  };

  test('they apply to the whole site', () => expect(lines.first, '/*'));

  test('no other site can embed the page or read its files', () {
    expect(headers['content-security-policy'], "frame-ancestors 'none'");
    expect(headers['x-frame-options'], 'DENY');
    expect(headers['cross-origin-resource-policy'], 'same-origin');
    expect(headers['cross-origin-opener-policy'], 'same-origin');
    // Cloudflare adds it with `*`; the `!` line takes it away.
    expect(lines.map((l) => l.trim()), contains('! Access-Control-Allow-Origin'));
  });

  test('the browser only connects encrypted and tells nobody the address', () {
    expect(headers['strict-transport-security'], startsWith('max-age=31536000'));
    expect(headers['referrer-policy'], 'no-referrer');
    expect(headers['x-content-type-options'], 'nosniff');
  });

  test('the page cannot use the camera, the microphone or the location', () {
    for (final feature in ['camera', 'microphone', 'geolocation', 'payment', 'usb']) {
      expect(headers['permissions-policy'], contains('$feature=()'));
    }
  });
}
