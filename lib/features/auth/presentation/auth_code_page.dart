import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../app_lock/providers.dart';
import '../domain/auth_mode.dart';
import '../providers.dart';

/// Seconds the user must wait before asking for another code, when the
/// repository does not know how many are left.
const resendCooldownSeconds = 60;

/// Step 2 of sign-in or sign-up: enter the 6-digit code. [email] is already
/// normalized; [mode] is reused when the code is requested again.
class AuthCodePage extends ConsumerStatefulWidget {
  const AuthCodePage({super.key, required this.email, required this.mode});

  final String email;
  final AuthMode mode;

  @override
  ConsumerState<AuthCodePage> createState() => _AuthCodePageState();
}

class _AuthCodePageState extends ConsumerState<AuthCodePage> {
  final _controller = TextEditingController();
  Timer? _timer;
  // Follows this screen's own request results, not the auth stream: the
  // repository does not re-emit `codeSent` for the same email.
  int _remaining = resendCooldownSeconds;
  bool _verifying = false;
  bool _resending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    // The code may have been sent before this page opened: the person went
    // back and asked for it again.
    final wait = ref.read(authRepositoryProvider).codeWait(widget.email);
    final seconds = (wait.inMilliseconds / 1000).ceil();
    setState(() => _remaining = seconds > 0 ? seconds : resendCooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _remaining = _remaining - 1);
      if (_remaining <= 0) t.cancel();
    });
  }

  String _message(Failure failure, String field) => failure is ValidationFailure
      ? (failure.fieldErrors[field] ?? failure.message)
      : failure.message;

  Future<void> _verify() async {
    setState(() {
      _verifying = true;
      _error = null;
    });
    // Read before: the router may take this page away once signed in.
    final lock = ref.read(appLockProvider.notifier);
    final result = await ref
        .read(authRepositoryProvider)
        .verifyCode(widget.email, _controller.text);
    // The code proves who is here, so the PIN is not asked on top of it.
    if (result.isOk) lock.identityConfirmed();
    if (!mounted) return;
    switch (result) {
      case Ok<void>():
        context.go(Routes.home);
      case Err<void>(:final failure):
        setState(() {
          _verifying = false;
          _error = _message(failure, 'code');
        });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _error = null;
    });
    final result = await ref
        .read(authRepositoryProvider)
        .requestCode(widget.email, mode: widget.mode);
    if (!mounted) return;
    setState(() => _resending = false);
    switch (result) {
      case Ok<void>():
        _startCooldown();
      case Err<void>(:final failure):
        // Rate limit: the server wants us to wait, so restart the countdown.
        if (failure is RateLimitFailure) _startCooldown();
        setState(() => _error = _message(failure, 'email'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = _verifying || _resending;
    final canResend = !busy && _remaining <= 0;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInCodeTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.lg, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.signInCodeSentTo(widget.email),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: Insets.sm),
                Text(l10n.signInCodeHint, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: Insets.lg),
                TextField(
                  key: const ValueKey('sign-in-code-field'),
                  controller: _controller,
                  enabled: !_verifying,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  textInputAction: TextInputAction.done,
                  // Digits plus the spaces/hyphens people paste with the code.
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9\s\-]')),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.signInCodeLabel,
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                  onSubmitted: (_) => busy ? null : _verify(),
                ),
                const SizedBox(height: Insets.lg),
                if (busy) const LinearProgressIndicator(),
                const SizedBox(height: Insets.sm),
                FilledButton(onPressed: busy ? null : _verify, child: Text(l10n.signInCodeAction)),
                const SizedBox(height: Insets.sm),
                TextButton(
                  key: const ValueKey('resend-code'),
                  onPressed: canResend ? _resend : null,
                  child: Text(_remaining > 0 ? l10n.signInResendIn(_remaining) : l10n.signInResend),
                ),
                TextButton(
                  onPressed: busy ? null : () => context.pop(),
                  child: Text(l10n.signInChangeEmail),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
