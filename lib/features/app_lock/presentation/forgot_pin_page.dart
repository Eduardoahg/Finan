import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../auth/domain/auth_state.dart';
import '../../auth/providers.dart';
import '../domain/mask_email.dart';
import '../providers.dart';
import 'new_pin_entry.dart';

enum _Step { send, code, newPin }

/// Confirms the account with a code sent to its email, then asks for a new
/// PIN, which opens the app.
class ForgotPinPage extends ConsumerStatefulWidget {
  const ForgotPinPage({super.key});

  @override
  ConsumerState<ForgotPinPage> createState() => _ForgotPinPageState();
}

class _ForgotPinPageState extends ConsumerState<ForgotPinPage> {
  static const int _cooldownSeconds = 60;

  final _code = TextEditingController();
  _Step _step = _Step.send;
  bool _busy = false;
  String? _error;
  Timer? _timer;
  int _remaining = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    _remaining = _cooldownSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining <= 1) t.cancel();
      setState(() => _remaining--);
    });
  }

  /// Runs [action] and keeps its problem on screen.
  Future<bool> _run(Future<Result<void>> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await action();
    if (!mounted) return false;
    setState(() {
      _busy = false;
      if (result case Err<void>(:final failure)) {
        // The server wants us to wait.
        if (failure is RateLimitFailure) _startCooldown();
        _error = switch (failure) {
          ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty =>
            fieldErrors.values.first,
          _ => failure.message,
        };
      }
    });
    return result.isOk;
  }

  Future<void> _send() async {
    if (!await _run(ref.read(authRepositoryProvider).requestIdentityCode)) return;
    setState(() {
      _step = _Step.code;
      _startCooldown();
    });
  }

  Future<void> _confirm() async {
    if (!await _run(() => ref.read(authRepositoryProvider).confirmIdentity(_code.text))) return;
    _timer?.cancel();
    setState(() => _step = _Step.newPin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPinTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: switch (_step) {
              _Step.send => _sendStep(l10n),
              _Step.code => _codeStep(l10n),
              _Step.newPin => NewPinEntry(
                busy: _busy,
                error: _error,
                // The lock opens by itself and takes this page with it.
                onChosen: (pin) => _run(() => ref.read(appLockProvider.notifier).setPin(pin)),
              ),
            },
          ),
        ],
      ),
    );
  }

  Widget _sendStep(AppLocalizations l10n) {
    final state = ref.read(authRepositoryProvider).current;
    final email = state is AuthSignedIn ? state.email : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.forgotPinBody(maskEmail(email))),
        const SizedBox(height: Insets.lg),
        if (_error case final error?) ...[
          Semantics(
            liveRegion: true,
            child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
          const SizedBox(height: Insets.lg),
        ],
        if (_busy) const LinearProgressIndicator(),
        FilledButton(
          onPressed: _busy || _remaining > 0 ? null : _send,
          child: Text(_remaining > 0 ? l10n.signInResendIn(_remaining) : l10n.forgotPinSend),
        ),
      ],
    );
  }

  Widget _codeStep(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const ValueKey('forgot-pin-code'),
        controller: _code,
        enabled: !_busy,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9\s\-]')),
          LengthLimitingTextInputFormatter(16),
        ],
        decoration: InputDecoration(
          labelText: l10n.signInCodeLabel,
          errorText: _error,
          errorMaxLines: 3,
        ),
        onSubmitted: (_) => _confirm(),
      ),
      const SizedBox(height: Insets.lg),
      if (_busy) const LinearProgressIndicator(),
      FilledButton(
        key: const ValueKey('forgot-pin-confirm'),
        onPressed: _busy ? null : _confirm,
        child: Text(l10n.forgotPinConfirm),
      ),
      const SizedBox(height: Insets.sm),
      TextButton(
        onPressed: _busy || _remaining > 0 ? null : _send,
        child: Text(_remaining > 0 ? l10n.signInResendIn(_remaining) : l10n.signInResend),
      ),
    ],
  );
}
