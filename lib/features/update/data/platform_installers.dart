import 'dart:io';
import 'dart:ui' show AppExitType;

import 'package:flutter/services.dart';

import '../domain/update_repository.dart';

/// Android's `PackageInstaller`, in `ApkInstaller.kt`. Android itself refuses
/// another app or another signature.
class AndroidInstaller implements PlatformInstaller {
  const AndroidInstaller();

  static const MethodChannel _channel = MethodChannel('finan/update');

  @override
  Future<bool> canInstall() async => await _channel.invokeMethod<bool>('canInstall') ?? false;

  @override
  Future<void> openPermissionSettings() => _channel.invokeMethod<void>('openPermissionSettings');

  /// Completes when the user rejects the confirmation or Android the file; on
  /// success Android closes the app before it can answer.
  @override
  Future<InstallOutcome> install(String path) async {
    try {
      final done = await _channel.invokeMethod<bool>('install', path);
      return (done ?? false) ? InstallOutcome.started : InstallOutcome.cancelled;
    } on PlatformException catch (e) {
      if (e.code == 'rejected') throw const UpdateRejected();
      rethrow;
    }
  }
}

/// Opens the setup program and closes the app, so its files can be replaced.
/// The setup opens the new version when it ends.
class WindowsInstaller implements PlatformInstaller {
  const WindowsInstaller();

  @override
  Future<bool> canInstall() async => true;

  @override
  Future<void> openPermissionSettings() async {}

  @override
  Future<InstallOutcome> install(String path) async {
    await Process.start(path, const ['/SILENT', '/NORESTART'], mode: ProcessStartMode.detached);
    await ServicesBinding.instance.exitApplication(AppExitType.required);
    return InstallOutcome.started;
  }
}
