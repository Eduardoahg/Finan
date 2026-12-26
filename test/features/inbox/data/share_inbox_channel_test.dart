import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/data/share_inbox_channel.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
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
    expect(await c.readSharedImage(), isA<Err<List<TextLine>>>());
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

  const line = {'text': 'RD\$ 900', 'left': 1, 'top': 2, 'right': 30, 'bottom': 22, 'slope': -4};

  Future<ImageTextError> readError(Object? answer) async {
    mock((_) async => answer);
    final r = await MethodChannelShareInbox().readSharedImage();
    return ((r as Err<List<TextLine>>).failure as ImageTextFailure).reason;
  }

  test('readSharedImage returns the lines with their position', () async {
    mock((_) async => [line]);
    final r = await MethodChannelShareInbox().readSharedImage();
    final found = (r as Ok<List<TextLine>>).value.single;
    expect(found.text, 'RD\$ 900');
    expect((found.left, found.top, found.right, found.bottom, found.slope), (1, 2, 30, 22, -4));
  });

  test('readSharedImage rejects bad data as unreadable', () async {
    for (final bad in <Object?>[
      null,
      'RD\$ 900',
      42,
      ['RD\$ 900'],
      [<Object?, Object?>{}],
      [
        {...line, 'left': '1'},
      ],
      [
        {...line}..remove('slope'),
      ],
    ]) {
      expect(await readError(bad), ImageTextError.unreadable, reason: '$bad');
    }
  });

  test('readSharedImage with only blank lines is noText', () async {
    expect(await readError(<Object?>[]), ImageTextError.noText);
    expect(
      await readError([
        {...line, 'text': '  '},
      ]),
      ImageTextError.noText,
    );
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
      expect(((r as Err<List<TextLine>>).failure as ImageTextFailure).reason, reason, reason: code);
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
