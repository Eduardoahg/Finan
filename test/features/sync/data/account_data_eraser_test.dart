import 'package:finan_app/core/db/open_databases.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/sync/data/account_data_eraser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_local_database_store.dart';
import 'account_database_bootstrap_test.dart' show MemRegistry;

Matcher _failed({required bool willRetry}) => isA<Err<void>>().having(
  (e) => e.failure,
  'failure',
  isA<LocalDeletionFailure>().having((f) => f.willRetry, 'willRetry', willRetry),
);

void main() {
  late FakeLocalDatabaseStore store;
  late MemRegistry registry;
  late Set<String> signedIn;
  late AccountDataEraser eraser;

  AccountDataEraser build() => AccountDataEraser(
    store: store,
    open: OpenDatabases(),
    registry: registry,
    isSignedIn: signedIn.contains,
  );

  setUp(() {
    store = FakeLocalDatabaseStore();
    registry = MemRegistry();
    signedIn = {};
    eraser = build();
  });

  test('a deletion that works remembers nothing', () async {
    expect(await eraser.erase('u1'), isA<Ok<void>>());
    expect(store.deleted, ['finan_u1']);
    expect(registry.pending, isEmpty);
  });

  test('a failed deletion is an Err, remembered, and retried at the next start', () async {
    store.deleteError = StateError('file in use');
    expect(await eraser.erase('u1'), _failed(willRetry: true));
    expect(registry.pending, {'u1'});

    // Still failing at the next start: remembered again.
    await build().retryPending();
    expect(registry.pending, {'u1'});

    store.deleteError = null;
    await build().retryPending();
    expect(store.deleted, ['finan_u1']);
    expect(registry.pending, isEmpty);
  });

  test('a failed deletion is an Err even when it cannot be remembered', () async {
    store.deleteError = StateError('file in use');
    registry.failPending = true;
    expect(await eraser.erase('u1'), _failed(willRetry: false));
  });

  test('the database of an account that signed in again is never deleted', () async {
    registry.pending.add('u1');
    await eraser.accountReturned('u1');
    expect(registry.pending, isEmpty);
    await build().retryPending();
    expect(store.deleted, isEmpty);

    // Signed in right now: neither a late request nor the retry touches it.
    signedIn.add('u1');
    registry.pending.add('u1');
    expect(await eraser.erase('u1'), _failed(willRetry: false));
    await eraser.retryPending();
    expect(store.deleted, isEmpty);
  });

  test('a remembered deletion that cannot be cancelled blocks the account', () async {
    registry
      ..pending.add('u1')
      ..failPendingWrites = true;
    await expectLater(eraser.accountReturned('u1'), throwsStateError);
    await eraser.accountReturned('u2'); // nothing remembered for it
    registry.failPending = true;
    // Unreadable, so nobody knows whether u2 is on the list.
    await expectLater(eraser.accountReturned('u2'), throwsStateError);
  });

  group('the original database', () {
    test('goes with the account that adopted it, and its mark stays', () async {
      registry.adopted = 'u1';
      expect(await eraser.erase('u1', includeLegacy: true), isA<Ok<void>>());
      expect(store.deleted, ['finan_u1', 'finan']);
      expect(registry.adopted, 'u1');
      expect(registry.pending, isEmpty);
    });

    for (final owner in [null, 'u2']) {
      test('survives when adopted by ${owner ?? 'nobody'}', () async {
        registry.adopted = owner;
        expect(await eraser.erase('u1', includeLegacy: true), isA<Ok<void>>());
        expect(store.deleted, ['finan_u1']);
      });
    }

    test('survives when the server says the account is gone', () async {
      registry.adopted = 'u1';
      expect(await eraser.erase('u1'), isA<Ok<void>>());
      expect(store.deleted, ['finan_u1']);
    });

    test('an unreadable registry deletes nothing and is tried again', () async {
      registry
        ..adopted = 'u1'
        ..failAdoptedRead = true;
      expect(await eraser.erase('u1', includeLegacy: true), _failed(willRetry: true));
      expect(store.deleted, isEmpty);

      registry.failAdoptedRead = false;
      await build().retryPending();
      expect(store.deleted, ['finan_u1', 'finan']);
    });

    test('a failed deletion of it is remembered and retried', () async {
      registry.adopted = 'u1';
      store.failing.add('finan');
      expect(await eraser.erase('u1', includeLegacy: true), _failed(willRetry: true));
      expect(registry.pending, {'u1'});

      // The "account gone" report that follows does not forget it.
      expect(await eraser.erase('u1'), isA<Ok<void>>());
      expect(registry.pending, {'u1'});

      store.failing.clear();
      store.deleted.clear();
      await build().retryPending();
      expect(store.deleted, contains('finan'));
      expect(registry.pending, isEmpty);
    });

    test('its retry is cancelled when the account signs in again', () async {
      registry.adopted = 'u1';
      store.failing.add('finan');
      await eraser.erase('u1', includeLegacy: true);
      store.failing.clear();
      store.deleted.clear();
      await eraser.accountReturned('u1');
      await build().retryPending();
      expect(store.deleted, isEmpty);
    });

    test('a remembered deletion without it never includes it', () async {
      registry.adopted = 'u1';
      store.deleteError = StateError('file in use');
      await eraser.erase('u1');
      store.deleteError = null;
      await build().retryPending();
      expect(store.deleted, ['finan_u1']);
    });
  });

  test('an account coming back waits for a deletion under way', () async {
    store.deleteDelay = const Duration(milliseconds: 20);
    final erasing = eraser.erase('u1');
    var returned = false;
    final returning = eraser.accountReturned('u1').then((_) => returned = true);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(returned, isFalse);
    await erasing;
    await returning;
    expect(store.deleted, ['finan_u1']);
  });
}
