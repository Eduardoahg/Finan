import 'package:finan_app/features/inbox/domain/captured_notification.dart';
import 'package:finan_app/features/inbox/domain/notification_capture.dart';

/// In-memory [NotificationCapture] that records what the screens ask of it.
class FakeNotificationCapture implements NotificationCapture {
  FakeNotificationCapture({
    this.supported = true,
    this.granted = true,
    this.enabled = false,
    Set<String> packages = const {},
    this.apps = const [
      LaunchableApp(packageName: 'com.example.popular', label: 'Popular'),
      LaunchableApp(packageName: 'com.example.sms', label: 'Mensajes'),
    ],
  }) : packages = {...packages};

  @override
  final bool supported;
  bool granted;
  bool enabled;
  Set<String> packages;
  final List<LaunchableApp> apps;

  int listCalls = 0;
  int statusCalls = 0;
  int clearCalls = 0;
  int openCalls = 0;
  int appInfoCalls = 0;
  final configs = <({bool enabled, Set<String> packages})>[];

  @override
  Future<CaptureStatus> status() async {
    statusCalls++;
    return CaptureStatus(accessGranted: granted, enabled: enabled, packages: {...packages});
  }

  @override
  Future<void> openAccessSettings() async => openCalls++;

  @override
  Future<void> openAppInfo() async => appInfoCalls++;

  @override
  Future<List<LaunchableApp>> listLaunchableApps() async {
    listCalls++;
    return apps;
  }

  @override
  Future<void> setConfig({required bool enabled, required Set<String> packages}) async {
    this.enabled = enabled;
    this.packages = {...packages};
    configs.add((enabled: enabled, packages: {...packages}));
  }

  @override
  Future<List<CapturedNotification>> drain() async => const [];

  @override
  Future<void> ack(List<String> ids) async {}

  @override
  Future<void> clear() async => clearCalls++;
}
