import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'presentation/fake_notification_capture.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeNotificationCapture capture;

  ProviderContainer start({
    required AuthState initial,
    bool cloud = true,
    bool supported = true,
  }) {
    auth = FakeAuthRepository(initial: initial);
    capture = FakeNotificationCapture(
      supported: supported,
      enabled: true,
      packages: {'com.example.popular'},
    );
    final c = ProviderContainer(
      overrides: [
        cloudEnabledProvider.overrideWithValue(cloud),
        if (cloud) authRepositoryProvider.overrideWithValue(auth),
        if (cloud) authStateProvider.overrideWith((ref) => auth.watchState()),
        notificationCaptureProvider.overrideWithValue(capture),
      ],
    );
    addTearDown(c.dispose);
    c.listen(notificationSessionEndProvider, (_, _) {});
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  const signedIn = AuthState.signedIn(email: 'ana@example.com', userId: 'u1');

  test('sign-out turns capture off and clears the queue', () async {
    start(initial: signedIn);
    await settle();
    expect(capture.enabled, isTrue);
    expect(capture.clearCalls, 0);

    auth.emit(const AuthState.local());
    await settle();
    expect(capture.enabled, isFalse);
    expect(capture.packages, isEmpty);
    expect(capture.clearCalls, 1);
  });

  test('another account taking over also resets capture', () async {
    start(initial: signedIn);
    await settle();
    auth.emit(const AuthState.signedIn(email: 'bob@example.com', userId: 'u2'));
    await settle();
    expect(capture.enabled, isFalse);
    expect(capture.clearCalls, 1);
  });

  test('a deleted or refused session (nobody signed in at start) resets capture', () async {
    start(initial: const AuthState.local());
    await settle();
    expect(capture.enabled, isFalse);
    expect(capture.clearCalls, 1);
  });

  test('staying signed in leaves capture alone', () async {
    start(initial: signedIn);
    await settle();
    auth.emit(signedIn);
    await settle();
    expect(capture.enabled, isTrue);
    expect(capture.clearCalls, 0);
  });

  test('does nothing with cloud off or capture unsupported', () async {
    start(initial: const AuthState.local(), cloud: false);
    await settle();
    expect(capture.clearCalls, 0);
    expect(capture.enabled, isTrue);

    start(initial: const AuthState.local(), supported: false);
    await settle();
    expect(capture.clearCalls, 0);
    expect(capture.configs, isEmpty);
  });
}
