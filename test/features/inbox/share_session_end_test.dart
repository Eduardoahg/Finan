import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'presentation/fake_share_inbox.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeShareInbox share;

  ProviderContainer start({required AuthState initial, bool cloud = true, bool supported = true}) {
    auth = FakeAuthRepository(initial: initial);
    share = FakeShareInbox(supported: supported, pending: null);
    final c = ProviderContainer(
      overrides: [
        cloudEnabledProvider.overrideWithValue(cloud),
        if (cloud) authRepositoryProvider.overrideWithValue(auth),
        if (cloud) authStateProvider.overrideWith((ref) => auth.watchState()),
        shareInboxProvider.overrideWithValue(share),
      ],
    );
    addTearDown(c.dispose);
    c.listen(shareSessionEndProvider, (_, _) {});
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  const signedIn = AuthState.signedIn(email: 'ana@example.com', userId: 'u1');

  test('sign-out forgets what was shared', () async {
    start(initial: signedIn);
    await settle();
    expect(share.clearCalls, 0);
    auth.emit(const AuthState.local());
    await settle();
    expect(share.clearCalls, 1);
  });

  test('another account taking over forgets what was shared', () async {
    start(initial: signedIn);
    await settle();
    auth.emit(const AuthState.signedIn(email: 'bob@example.com', userId: 'u2'));
    await settle();
    expect(share.clearCalls, 1);
  });

  test('nobody signed in at start keeps it, also after signing in', () async {
    start(initial: const AuthState.local());
    await settle();
    expect(share.clearCalls, 0);
    auth.emit(signedIn);
    await settle();
    expect(share.clearCalls, 0);
  });

  test('staying signed in keeps it', () async {
    start(initial: signedIn);
    await settle();
    auth.emit(signedIn);
    await settle();
    expect(share.clearCalls, 0);
  });

  test('does nothing with cloud off or sharing unsupported', () async {
    start(initial: const AuthState.local(), cloud: false);
    await settle();
    expect(share.clearCalls, 0);
    start(initial: const AuthState.local(), supported: false);
    await settle();
    expect(share.clearCalls, 0);
  });
}
