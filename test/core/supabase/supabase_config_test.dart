import 'package:finan_app/core/supabase/supabase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty url or key is not configured', () {
    expect(const SupabaseConfig(url: '', anonKey: '').isConfigured, isFalse);
    expect(const SupabaseConfig(url: 'https://x.supabase.co', anonKey: '').isConfigured, isFalse);
    expect(const SupabaseConfig(url: '', anonKey: 'k').isConfigured, isFalse);
  });

  test('https url and key is configured', () {
    expect(const SupabaseConfig(url: 'https://x.supabase.co', anonKey: 'k').isConfigured, isTrue);
  });

  test('http url is not configured', () {
    expect(const SupabaseConfig(url: 'http://x.supabase.co', anonKey: 'k').isConfigured, isFalse);
  });
}
