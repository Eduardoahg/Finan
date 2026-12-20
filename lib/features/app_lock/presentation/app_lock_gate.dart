import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/clock.dart';
import '../../../l10n/l10n.dart';
import '../domain/auto_lock_policy.dart';
import '../providers.dart';
import 'lock_logo.dart';
import 'lock_page.dart';
import 'lock_platform.dart';

/// Covers the whole app while it is locked, dialogs and messages included.
/// Not a route: [child] stays alive underneath, so after the PIN the user is
/// where they were.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver {
  final _lockNavigator = GlobalKey<NavigatorState>(debugLabel: 'app-lock');

  /// Locks by time while away, for windows that stay visible.
  Timer? _awayTimer;
  int? _leftAtMs;

  Timer? _idleTimer;
  int _lastUseMs = 0;
  bool _covered = false;

  /// Focus to give back after the PIN.
  FocusNode? _focusBefore;

  AppLock get _lock => ref.read(appLockProvider.notifier);
  int get _now => ref.read(clockProvider).now().millisecondsSinceEpoch;

  /// Whether there is an open lock that may have to close.
  bool get _armed => ref.read(appLockProvider).enabled && !ref.read(isAppLockedProvider);

  @override
  void initState() {
    super.initState();
    // Before the router registers its own observer: the first one to handle
    // "back" wins, and the page underneath must not move.
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    ref
      ..listenManual(isAppLockedProvider, (_, locked) => _onLockChanged(locked: locked))
      ..listenManual(appLockProvider.select((s) => s.enabled), (_, _) => _startIdle());
  }

  @override
  void dispose() {
    _awayTimer?.cancel();
    _idleTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onLockChanged({required bool locked}) {
    if (locked) {
      _focusBefore = FocusManager.instance.primaryFocus;
      _idleTimer?.cancel();
      return;
    }
    _startIdle();
    final focus = _focusBefore;
    _focusBefore = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (focus?.context?.mounted ?? false)) focus!.requestFocus();
    });
  }

  @override
  Future<bool> didPopRoute() async {
    if (!ref.read(isAppLockedProvider)) return false;
    final popped = await _lockNavigator.currentState?.maybePop() ?? false;
    if (!popped) unawaited(SystemNavigator.pop());
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onReturn();
    } else if (state != AppLifecycleState.inactive || isWindowedPlatform) {
      _onLeave();
    }
  }

  void _onLeave() {
    if (_leftAtMs != null || !_armed) return;
    final record = ref.read(appLockProvider).record;
    final delay = (record?.delay ?? AutoLockDelay.immediately).duration;
    _leftAtMs = _now;
    _idleTimer?.cancel();
    if (isWindowedPlatform && (record?.hideOnBlur ?? true)) setState(() => _covered = true);
    if (delay == Duration.zero) {
      _lock.lock();
    } else {
      _awayTimer = Timer(delay, _lock.lock);
    }
  }

  void _onReturn() {
    _awayTimer?.cancel();
    final left = _leftAtMs;
    _leftAtMs = null;
    if (left != null) {
      final delay = ref.read(appLockProvider).record?.delay ?? AutoLockDelay.immediately;
      if (AutoLockPolicy.shouldLock(leftAtMs: left, nowMs: _now, after: delay.duration)) {
        _lock.lock();
      }
    }
    if (_covered) setState(() => _covered = false);
    _startIdle();
  }

  bool _onKey(KeyEvent _) {
    _onUse();
    return false;
  }

  void _onPointer(PointerEvent _) => _onUse();

  void _onUse() {
    final now = _now;
    // Timers stop while the computer sleeps: the first use after it must not
    // hide the time that passed.
    final counting = isWindowedPlatform && _leftAtMs == null && _armed;
    if (counting && _idlePassed(now)) {
      _lock.lock();
    } else {
      _lastUseMs = now;
    }
  }

  bool _idlePassed(int now) =>
      AutoLockPolicy.shouldLock(leftAtMs: _lastUseMs, nowMs: now, after: AutoLockPolicy.idle);

  /// Starts counting the time without keyboard or mouse from now.
  void _startIdle() {
    _idleTimer?.cancel();
    if (!isWindowedPlatform || !_armed || _leftAtMs != null) return;
    _lastUseMs = _now;
    _idleTimer = Timer(AutoLockPolicy.idle, _checkIdle);
  }

  void _checkIdle() {
    if (!_armed) return;
    final now = _now;
    if (_idlePassed(now)) {
      _lock.lock();
      return;
    }
    final used = Duration(milliseconds: now - _lastUseMs);
    _idleTimer = Timer(AutoLockPolicy.idle - used, _checkIdle);
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(isAppLockedProvider);
    final hidden = locked || _covered;
    return Listener(
      onPointerDown: _onPointer,
      onPointerMove: _onPointer,
      onPointerHover: _onPointer,
      onPointerSignal: _onPointer,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The shape of this branch never changes, so the pages keep their
          // state. Offstage also takes it out of touch and accessibility.
          Offstage(
            offstage: hidden,
            child: TickerMode(
              enabled: !locked,
              child: ExcludeFocus(excluding: locked, child: widget.child),
            ),
          ),
          if (locked)
            // Its own messenger: messages of the app must not show here.
            ScaffoldMessenger(
              child: HeroControllerScope.none(
                child: Navigator(
                  key: _lockNavigator,
                  onGenerateRoute: (settings) => PageRouteBuilder<void>(
                    settings: settings,
                    pageBuilder: (_, _, _) => const LockPage(),
                  ),
                ),
              ),
            ),
          if (_covered) const _Cover(),
        ],
      ),
    );
  }
}

/// Shown while another window is in front.
class _Cover extends StatelessWidget {
  const _Cover();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.lockCovered,
    child: ColoredBox(
      color: context.finanColors.background,
      child: const Center(child: LockLogo()),
    ),
  );
}
