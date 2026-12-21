import 'package:finan_app/features/inbox/data/notification_capture_channel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('finan/notifications');
  final calls = <MethodCall>[];

  Map<String, Object?> good(String id) => {
    'id': id,
    'packageName': 'p',
    'appLabel': 'A',
    'postedAtMs': 1,
    'notificationKey': 'k',
    'text': 't',
  };

  void mock(Future<Object?> Function(MethodCall) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) {
        calls.add(call);
        return handler(call);
      },
    );
  }

  setUp(calls.clear);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
  });

  test('off Android nothing is called and defaults are safe', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    mock((_) async => fail('must not be called'));
    final c = MethodChannelNotificationCapture();
    expect(c.supported, isFalse);
    expect((await c.status()).accessGranted, isFalse);
    expect(await c.drain(), isEmpty);
    expect(await c.listLaunchableApps(), isEmpty);
    await c.ack(['a']);
    await c.clear();
    expect(calls, isEmpty);
  });

  test('a malformed map is acked and skipped', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mock((call) async {
      if (call.method == 'drain') {
        return [
          good('a'),
          {'id': 'bad', 'text': 1},
          {'nope': true},
        ];
      }
      return null;
    });
    final drained = await MethodChannelNotificationCapture().drain();
    expect(drained.map((e) => e.id), ['a']);
    final ack = calls.singleWhere((c) => c.method == 'ack');
    expect(ack.arguments, ['bad']);
  });

  test('a platform error gives the safe default', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mock((_) async => throw PlatformException(code: 'x'));
    final c = MethodChannelNotificationCapture();
    expect(await c.drain(), isEmpty);
    expect((await c.status()).enabled, isFalse);
    await c.setConfig(enabled: true, packages: {'p'});
  });

  test('status and setConfig use the agreed shapes', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mock((call) async => call.method == 'status'
        ? {'accessGranted': true, 'enabled': true, 'packages': ['p', 'q']}
        : null);
    final c = MethodChannelNotificationCapture();
    final s = await c.status();
    expect(s.accessGranted && s.enabled, isTrue);
    expect(s.packages, {'p', 'q'});
    await c.setConfig(enabled: false, packages: {'p'});
    final cfg = calls.singleWhere((x) => x.method == 'setConfig');
    expect(cfg.arguments, {'enabled': false, 'packages': ['p']});
  });
}
