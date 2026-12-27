import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/release_version.dart';
import '../domain/update_info.dart';
import '../domain/update_repository.dart';
import 'io_update_repository.dart';
import 'platform_installers.dart';
import 'update_public_key.dart';

UpdateRepository createUpdateRepository(ReleaseVersion current) => IoUpdateRepository(
  base: Uri.parse('https://github.com/Eduardoahg/Finan/releases'),
  current: current,
  target: Platform.isAndroid ? UpdateTarget.android : UpdateTarget.windows,
  installer: Platform.isAndroid ? const AndroidInstaller() : const WindowsInstaller(),
  directory: getTemporaryDirectory,
  publicKey: updatePublicKey,
);
