import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/receipts/data/receipt_camera_channel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('finan/camera');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('returns the photo, null when cancelled and a failure on errors', () async {
    final camera = MethodChannelReceiptCamera();
    expect(camera.supported, isTrue);

    messenger.setMockMethodCallHandler(channel, (_) async => Uint8List.fromList([1, 2]));
    expect((await camera.takePhoto() as Ok<Uint8List?>).value, [1, 2]);

    messenger.setMockMethodCallHandler(channel, (_) async => null);
    expect((await camera.takePhoto() as Ok<Uint8List?>).value, isNull);

    messenger.setMockMethodCallHandler(channel, (_) => throw PlatformException(code: 'noCamera'));
    expect(await camera.takePhoto(), isA<Err<Uint8List?>>());
  });

  test('is only offered on Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(MethodChannelReceiptCamera().supported, isFalse);
    expect(await MethodChannelReceiptCamera().takePhoto(), isA<Err<Uint8List?>>());
  });
}
