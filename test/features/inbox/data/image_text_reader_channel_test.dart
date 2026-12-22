import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/data/image_text_reader_channel.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('finan/ocr');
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

  ImageTextError? reasonOf(Result<String> r) => switch (r) {
    Err(failure: ImageTextFailure(:final reason)) => reason,
    _ => null,
  };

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

  test('readImage maps text and every error code', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    final reader = MethodChannelImageTextReader();
    expect(reader.supported, isTrue);

    mock((_) async => 'RD\$ 500 Consumo');
    final ok = await reader.read(bytes);
    expect(ok, isA<Ok<String>>());
    expect((ok as Ok<String>).value, 'RD\$ 500 Consumo');
    expect(calls.single.method, 'readImage');
    expect(calls.single.arguments, bytes);

    const codes = {
      'tooLarge': ImageTextError.tooLarge,
      'unreadable': ImageTextError.unreadable,
      'noText': ImageTextError.noText,
      'noOcrLanguage': ImageTextError.noOcrLanguage,
      'somethingElse': ImageTextError.unreadable,
    };
    for (final entry in codes.entries) {
      mock((_) async => throw PlatformException(code: entry.key));
      expect(reasonOf(await reader.read(bytes)), entry.value, reason: entry.key);
    }

    mock((_) async => '  \n ');
    expect(reasonOf(await reader.read(bytes)), ImageTextError.noText);

    mock((_) async => null);
    expect(reasonOf(await reader.read(bytes)), ImageTextError.unreadable);

    // Windows before its native side exists.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
    expect(reasonOf(await reader.read(bytes)), ImageTextError.unreadable);
  });

  test('bytes over 10 MB are refused before calling native', () async {
    mock((_) async => 'text');
    final reader = MethodChannelImageTextReader();
    final r = await reader.read(Uint8List(kMaxImageBytes + 1));
    expect(reasonOf(r), ImageTextError.tooLarge);
    expect(calls, isEmpty);
    expect(await reader.read(Uint8List(0)), isA<Err<String>>());
    expect(calls, isEmpty);
  });

  test('supported on Android and Windows only', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(MethodChannelImageTextReader().supported, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(MethodChannelImageTextReader().supported, isFalse);
  });

  test('readLines maps the lines with their position', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    final reader = MethodChannelImageTextReader();
    const line = {'text': 'TOTAL', 'left': 1, 'top': 2.5, 'right': 30, 'bottom': 12, 'angle': 1.5};

    mock((_) async => [line]);
    final found = (await reader.readLines(bytes) as Ok<List<TextLine>>).value.single;
    expect(calls.single.method, 'readLines');
    expect(found.text, 'TOTAL');
    expect([found.left, found.top, found.right, found.bottom, found.angle], [1, 2.5, 30, 12, 1.5]);

    Future<ImageTextError?> reason() async => switch (await reader.readLines(bytes)) {
      Err(failure: ImageTextFailure(:final reason)) => reason,
      _ => null,
    };
    mock((_) async => <Object?>[]);
    expect(await reason(), ImageTextError.noText);
    mock(
      (_) async => [
        {'text': 'TOTAL'},
      ],
    );
    expect(await reason(), ImageTextError.unreadable);
    mock((_) => throw PlatformException(code: 'tooLarge'));
    expect(await reason(), ImageTextError.tooLarge);
  });
}
