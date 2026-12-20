import '../../../core/result/result.dart';
import 'update_info.dart';

enum InstallOutcome {
  /// The system took over: the app closes, reloads or is replaced.
  started,

  /// The user stopped it, here or in the system's confirmation.
  cancelled,
}

/// Finds and installs new versions of the app.
abstract interface class UpdateRepository {
  /// The published version if it is newer than this one, else null.
  Future<Result<UpdateInfo?>> check();

  /// Whether the system lets the app install (Android asks for a permission).
  Future<bool> canInstall();

  Future<void> openPermissionSettings();

  /// Downloads [info] and hands it to the system. [onProgress] gets each new
  /// whole percent, up to 100; completing [cancel] stops the download.
  Future<Result<InstallOutcome>> install(
    UpdateInfo info, {
    void Function(int percent)? onProgress,
    Future<void>? cancel,
  });
}

/// Hands a downloaded installer to the operating system.
abstract interface class PlatformInstaller {
  Future<bool> canInstall();

  Future<void> openPermissionSettings();

  /// Installs the file at [path].
  Future<InstallOutcome> install(String path);
}

/// The system refused the installer (another signature, or not compatible).
class UpdateRejected implements Exception {
  const UpdateRejected();
}
