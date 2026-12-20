import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/l10n.dart';
import '../domain/attempt_policy.dart';
import '../providers.dart';
import 'pin_pad.dart';

/// Pad that checks the current PIN, with the attempts left and the wait.
class PinCheck extends ConsumerStatefulWidget {
  const PinCheck({required this.check, this.onAccepted, this.onBiometrics, super.key});

  final Future<PinAttempt> Function(String pin) check;
  final VoidCallback? onAccepted;
  final VoidCallback? onBiometrics;

  @override
  ConsumerState<PinCheck> createState() => _PinCheckState();
}

class _PinCheckState extends ConsumerState<PinCheck> {
  Timer? _timer;
  Duration _wait = Duration.zero;
  bool _wrong = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // May correct the stored wait, which a build must not do.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshWait());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refreshWait() {
    if (!mounted) return;
    final wait = ref.read(appLockProvider.notifier).remainingWait();
    if (wait == Duration.zero) {
      _timer?.cancel();
      _timer = null;
      // The wait ended: the old message no longer says anything true.
      if (_wait > Duration.zero) _wrong = false;
    } else {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _refreshWait());
    }
    setState(() => _wait = wait);
  }

  Future<void> _check(String pin) async {
    _failed = false;
    final attempt = await widget.check(pin);
    if (!mounted) return;
    switch (attempt) {
      case PinAttempt.accepted:
        widget.onAccepted?.call();
      case PinAttempt.rejected:
        _wrong = true;
        _refreshWait();
      case PinAttempt.waiting:
        _refreshWait();
      case PinAttempt.failed:
        setState(() => _failed = true);
      case PinAttempt.busy:
        break;
    }
  }

  static String _clock(Duration d) {
    final seconds = (d.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lock = ref.watch(appLockProvider);
    final waiting = _wait > Duration.zero;
    final left = AttemptPolicy.attemptsLeft(lock.record?.failures ?? 0);
    final message = waiting
        ? l10n.lockWait(_clock(_wait))
        : _failed
        ? l10n.lockFailed
        : !_wrong
        ? null
        : left > 0
        ? l10n.lockWrong(left)
        : l10n.lockWrongNoCount;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Room kept for the message: the pad must not jump under the finger.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: lock.checking
              ? const Center(child: SizedBox(width: 160, child: LinearProgressIndicator()))
              : message == null
              ? null
              : Semantics(
                  // Every second would be announced otherwise.
                  liveRegion: !waiting,
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: context.finanColors.error),
                  ),
                ),
        ),
        PinPad(
          enabled: !waiting && !lock.checking,
          onCompleted: _check,
          onBiometrics: widget.onBiometrics,
        ),
      ],
    );
  }
}
