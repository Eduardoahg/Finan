import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/data/share_inbox_channel.dart';
import 'package:finan_app/features/inbox/domain/share_inbox.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('finan/share');
  final calls = <MethodCall>[];

  void mock(Future<Object?> Function(MethodCall) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) {
        calls.add(call);
        return handler(call);
      },
    );
  }

  setUp(() {
    calls.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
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
    final c = MethodChannelShareInbox();
    expect(c.supported, isFalse);
    expect(await c.takePending(), isNull);
    expect(await c.readSharedImage(), isA<Err<String>>());
    expect(await c.onShared.isEmpty, isTrue);
    await c.clear();
    expect(calls, isEmpty);
  });

  test('takePending maps text, image and null', () async {
    Object? answer;
    mock((_) async => answer);
    final c = MethodChannelShareInbox();

    answer = {'type': 'text', 'text': 'RD\$ 500'};
    expect(((await c.takePending())! as SharedText).text, 'RD\$ 500');

    answer = {'type': 'image'};
    expect(await c.takePending(), isA<SharedImage>());

    answer = null;
    expect(await c.takePending(), isNull);

    answer = {'type': 'text', 'text': 'a' * 12000};
    expect(((await c.takePending())! as SharedText).text.length, 10000);
  });

  test('a malformed map is treated as nothing shared', () async {
    Object? answer;
    mock((_) async => answer);
    final c = MethodChannelShareInbox();
    for (final bad in <Object?>[
      'text',
      42,
      <Object?, Object?>{},
      {'type': 'video'},
      {'type': 'text'},
      {'type': 'text', 'text': 7},
      {'type': 'text', 'text': '   '},
    ]) {
      answer = bad;
      expect(await c.takePending(), isNull, reason: '$bad');
    }
  });

  test('takePending swallows native failures', () async {
    mock((_) async => throw PlatformException(code: 'boom'));
    expect(await MethodChannelShareInbox().takePending(), isNull);
  });

  test('readSharedImage returns the text', () async {
    mock((_) async => 'RD\$ 900');
    final r = await MethodChannelShareInbox().readSharedImage();
    expect((r as Ok<String>).value, 'RD\$ 900');
  });

  test('readSharedImage maps error codes to ImageTextFailure', () async {
    final c = MethodChannelShareInbox();
    for (final (code, reason) in [
      ('tooLarge', ImageTextError.tooLarge),
      ('unreadable', ImageTextError.unreadable),
      ('noText', ImageTextError.noText),
      ('weird', ImageTextError.unreadable),
    ]) {
      mock((_) async => throw PlatformException(code: code));
      final r = await c.readSharedImage();
      expect(((r as Err<String>).failure as ImageTextFailure).reason, reason, reason: code);
    }
  });

  test('onShared fires when native calls it', () async {
    final c = MethodChannelShareInbox();
    var fired = 0;
    final sub = c.onShared.listen((_) => fired++);
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'finan/share',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('onShared')),
      (_) {},
    );
    expect(fired, 1);
    await sub.cancel();
  });

  test('clear calls native clear and tolerates a native side without it', () async {
    mock((_) async => null);
    await MethodChannelShareInbox().clear();
    expect(calls.single.method, 'clear');

    mock((_) async => throw MissingPluginException());
    await MethodChannelShareInbox().clear();
    mock((_) async => throw PlatformException(code: 'boom'));
    await MethodChannelShareInbox().clear();
  });
}
