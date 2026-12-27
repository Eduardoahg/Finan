import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/update/data/update_snooze_store.dart';
import 'package:finan_app/features/update/domain/release_version.dart';
import 'package:finan_app/features/update/domain/update_info.dart';
import 'package:finan_app/features/update/domain/update_repository.dart';

final UpdateInfo newVersion = UpdateInfo(
  version: ReleaseVersion.tryParse('9.0.0')!,
  notes: '- Algo nuevo',
  file: UpdateFile(name: 'finan-9.0.0.apk', size: 10, sha256: 'a' * 64),
);

class FakeUpdateRepository implements UpdateRepository {
  Result<UpdateInfo?> found = const Ok(null);
  bool allowed = true;
  int checks = 0;
  int installs = 0;
  int settingsOpened = 0;

  /// Download under way, controlled by the test.
  late Completer<Result<InstallOutcome>> download;
  void Function(int percent)? onProgress;

  @override
  Future<Result<UpdateInfo?>> check() async {
    checks++;
    return found;
  }

  @override
  Future<bool> canInstall() async => allowed;

  @override
  Future<void> openPermissionSettings() async => settingsOpened++;

  @override
  Future<Result<InstallOutcome>> install(
    UpdateInfo info, {
    void Function(int percent)? onProgress,
    Future<void>? cancel,
  }) {
    installs++;
    this.onProgress = onProgress;
    final current = download = Completer();
    unawaited(
      cancel?.then((_) {
        if (!current.isCompleted) current.complete(const Ok(InstallOutcome.cancelled));
      }),
    );
    return current.future;
  }
}

class MemorySnoozeStore implements UpdateSnoozeStore {
  String? day;

  @override
  Future<String?> read() async => day;

  @override
  Future<void> write(String day) async => this.day = day;
}
