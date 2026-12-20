import 'package:finan_app/core/privacy/device_privacy.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/app_lock/providers.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/recurring/providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/app_lock/fakes.dart';
import '../supabase/memory_key_value_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryKeyValueStore memory;
  late DevicePrivacyStore store;
  setUp(() => store = DevicePrivacyStore(memory = MemoryKeyValueStore()));

  ProviderContainer start(Set<PrivacyFlag> initial, {StoredLock lock = const NoLock()}) {
    final c = ProviderContainer(
      overrides: [
        cloudEnabledProvider.overrideWithValue(false),
        devicePrivacyStoreProvider.overrideWithValue(store),
        initialPrivacyProvider.overrideWithValue(initial),
        initialLockProvider.overrideWithValue(lock),
        lockStoreProvider.overrideWithValue(FakeLockStore(lock)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('hiding amounts survives a restart', () async {
    expect(await store.read(), isEmpty);
    final c = start(await store.read());
    expect(c.read(privacyModeProvider), isFalse);
    c.read(privacyModeProvider.notifier).toggle();
    await pumpEventQueue();
    expect(start(await store.read()).read(privacyModeProvider), isTrue);

    c.read(privacyModeProvider.notifier).toggle();
    await pumpEventQueue();
    expect(await store.read(), isEmpty);
  });

  test('a failing store changes nothing on screen', () async {
    memory.broken = true;
    expect(await store.read(), isEmpty);
    final c = start({});
    c.read(privacyModeProvider.notifier).toggle();
    await pumpEventQueue();
    expect(c.read(privacyModeProvider), isTrue);
  });

  test('notices carry no amounts with the lock on or the amounts hidden', () {
    expect(start({}).read(hideNoticeAmountsProvider), isFalse);
    expect(start({PrivacyFlag.hideAmounts}).read(hideNoticeAmountsProvider), isTrue);
    expect(
      start({}, lock: SavedLock(fakeRecord(userId: null))).read(hideNoticeAmountsProvider),
      isTrue,
    );
  });

  group('screenshots', () {
    const channel = MethodChannel('finan/privacy');
    final calls = <MethodCall>[];
    var fail = false;
    setUp(() {
      calls.clear();
      fail = false;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          calls.add(call);
          if (fail) throw PlatformException(code: 'x');
          return call.method == 'canBlockScreenshots' ? true : null;
        },
      );
    });
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('the switch tells Android and is remembered', () async {
      final c = start({});
      expect(await c.read(canBlockScreenshotsProvider.future), isTrue);
      expect(await c.read(blockScreenshotsProvider.notifier).set(on: true), isTrue);
      expect(calls.last.method, 'setBlockScreenshots');
      expect(calls.last.arguments, isTrue);
      expect(c.read(blockScreenshotsProvider), isTrue);
      expect(await store.read(), {PrivacyFlag.blockScreenshots});
    });

    test('stays as it was when Android refuses', () async {
      fail = true;
      final c = start({});
      expect(await c.read(blockScreenshotsProvider.notifier).set(on: true), isFalse);
      expect(c.read(blockScreenshotsProvider), isFalse);
      expect(await store.read(), isEmpty);
    });

    test('is not offered outside Android', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(await start({}).read(canBlockScreenshotsProvider.future), isFalse);
      expect(calls, isEmpty);
    });
  });
}
