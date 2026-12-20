import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/app_version.dart';
import '../../core/supabase/secure_session_storage.dart';
import 'data/create_update_repository.dart';
import 'data/update_snooze_store.dart';
import 'domain/release_version.dart';
import 'domain/update_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
UpdateRepository updateRepository(Ref ref) =>
    createUpdateRepository(ReleaseVersion.tryParse(appVersion)!);

@Riverpod(keepAlive: true)
UpdateSnoozeStore updateSnoozeStore(Ref ref) =>
    SecureUpdateSnoozeStore(FlutterSecureKeyValueStore());

/// Whether the app looks for updates by itself: only builds people install.
@Riverpod(keepAlive: true)
bool autoUpdateCheck(Ref ref) => kReleaseMode;
