import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../auth/providers.dart';
import '../providers.dart';
import 'biometric_prompt.dart';
import 'forgot_pin_page.dart';
import 'lock_logo.dart';
import 'pin_check.dart';

/// Asks for the PIN. Biometrics, when on, are offered once by themselves.
class LockPage extends ConsumerStatefulWidget {
  const LockPage({super.key});

  @override
  ConsumerState<LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<LockPage> {
  late final AppLifecycleListener _lifecycle;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _askOnce);
    WidgetsBinding.instance.addPostFrameCallback((_) => _askOnce());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool get _biometrics => ref.read(appLockProvider).record?.biometrics ?? false;

  /// The app may lock while leaving: then it asks when the user is back.
  void _askOnce() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final inFront = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (_asked || !mounted || !inFront || !_biometrics) return;
    _asked = true;
    unawaited(_ask());
  }

  Future<void> _ask() async {
    final lock = ref.read(appLockProvider.notifier);
    if (await askBiometrics(context, ref)) await lock.unlockWithBiometrics();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lock = ref.watch(appLockProvider);
    final canRecover = ref.watch(cloudEnabledProvider);
    return Scaffold(
      key: const ValueKey('lock-page'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.lg),
            child: ConstrainedContent(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LockLogo(),
                  const SizedBox(height: Insets.xl),
                  if (lock.unreadable) ...[
                    Text(l10n.lockUnreadable, textAlign: TextAlign.center),
                    const SizedBox(height: Insets.lg),
                    FilledButton(
                      onPressed: ref.read(appLockProvider.notifier).reload,
                      child: Text(l10n.lockRetry),
                    ),
                  ] else ...[
                    Text(l10n.lockTitle, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: Insets.sm),
                    PinCheck(
                      check: ref.read(appLockProvider.notifier).tryPin,
                      onBiometrics: (lock.record?.biometrics ?? false) ? _ask : null,
                    ),
                  ],
                  if (canRecover) ...[
                    const SizedBox(height: Insets.md),
                    TextButton(
                      key: const ValueKey('lock-forgot'),
                      onPressed: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => const ForgotPinPage())),
                      child: Text(l10n.lockForgot),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
