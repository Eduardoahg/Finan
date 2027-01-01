import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Web page only runs its own code and only talks to its own site and
/// Supabase.
void main() {
  final page = File('web/index.html').readAsStringSync();
  final policy = RegExp(r'<meta http-equiv="Content-Security-Policy"\s+content="([^"]+)"')
      .firstMatch(page)
      ?.group(1);

  Map<String, List<String>> directives() => {
    for (final part in policy!.split(';').map((p) => p.trim()).where((p) => p.isNotEmpty))
      part.split(RegExp(r'\s+')).first: part.split(RegExp(r'\s+')).skip(1).toList(),
  };

  test('the page declares a policy', () => expect(policy, isNotNull));

  test('only its own code runs', () {
    final d = directives();
    expect(d['default-src'], ["'self'"]);
    expect(d['script-src'], ["'self'", "'wasm-unsafe-eval'"]);
    expect(policy, isNot(contains("'unsafe-eval'")));
    expect(d['object-src'], ["'none'"]);
    expect(d['base-uri'], ["'self'"]);
  });

  // Any other Supabase project would be a place to send the data to.
  test('it talks only to its own site, its Supabase project and the font fallback', () {
    final d = directives();
    expect(d['connect-src'], [
      "'self'",
      'https://qzwlixitfherrdesthan.supabase.co',
      'wss://qzwlixitfherrdesthan.supabase.co',
      'https://fonts.gstatic.com',
    ]);
    expect(d['font-src'], ["'self'", 'https://fonts.gstatic.com']);
    final hosts = RegExp(r'https?://[^\s;]+|wss://[^\s;]+').allMatches(policy!).map((m) => m[0]);
    expect(hosts.toSet(), {
      'https://qzwlixitfherrdesthan.supabase.co',
      'wss://qzwlixitfherrdesthan.supabase.co',
      'https://fonts.gstatic.com',
    });
  });

  test('the page has no inline script', () {
    final scripts = RegExp(r'<script([^>]*)>(.*?)</script>', dotAll: true).allMatches(page);
    for (final s in scripts) {
      expect(s.group(1), contains('src='));
      expect(s.group(2)!.trim(), isEmpty);
    }
  });
}
