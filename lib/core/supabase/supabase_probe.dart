import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Reachability probe: one tiny RLS-protected read.
///
/// A [PostgrestException] means the server answered, so we are online. Any
/// other error, or no answer within 5 s, counts as offline.
Future<bool> probeSupabase(SupabaseClient client) async {
  try {
    await client.from('accounts').select('id').limit(1).timeout(const Duration(seconds: 5));
    return true;
  } on PostgrestException {
    return true;
  } on Object {
    return false;
  }
}
