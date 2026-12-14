import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/auth_input.dart';
import '../domain/auth_mode.dart';
import '../providers.dart';
import 'auth_code_args.dart';

/// Step 1 of sign-in or sign-up: ask for the email and send the code.
class AuthEmailPage extends ConsumerStatefulWidget {
  const AuthEmailPage({super.key, required this.mode, this.initialEmail});

  final AuthMode mode;
  final String? initialEmail;

  @override
  ConsumerState<AuthEmailPage> createState() => _AuthEmailPageState();
}

class _AuthEmailPageState extends ConsumerState<AuthEmailPage> {
  late final _controller = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  String? _error;
  bool _notFound = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
      _notFound = false;
    });
    final raw = _controller.text;
    final result = await ref.read(authRepositoryProvider).requestCode(raw, mode: widget.mode);
    if (!mounted) return;
    switch (result) {
      case Ok<void>():
        setState(() => _busy = false);
        await context.push(
          Routes.authCode,
          extra: AuthCodeArgs(email: normalizeEmail(raw) ?? raw.trim(), mode: widget.mode),
        );
      case Err<void>(:final failure):
        setState(() {
          _busy = false;
          _notFound = failure is AccountNotFoundFailure;
          _error = failure is ValidationFailure
              ? (failure.fieldErrors['email'] ?? failure.message)
              : failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final signUp = widget.mode == AuthMode.signUp;
    return Scaffold(
      appBar: AppBar(title: Text(signUp ? l10n.authSignUpTitle : l10n.authSignInTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.lg, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.authEmailHint, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: Insets.lg),
                TextField(
                  key: const ValueKey('sign-in-email-field'),
                  controller: _controller,
                  enabled: !_busy,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(
                    labelText: l10n.signInEmailLabel,
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                  onSubmitted: (_) => _busy ? null : _send(),
                ),
                const SizedBox(height: Insets.lg),
                if (_busy) const LinearProgressIndicator(),
                const SizedBox(height: Insets.sm),
                FilledButton(onPressed: _busy ? null : _send, child: Text(l10n.authSendCode)),
                if (_notFound)
                  TextButton(
                    key: const ValueKey('switch-to-sign-up'),
                    onPressed: () => context.go(Routes.signUp, extra: _controller.text.trim()),
                    child: Text(l10n.welcomeSignUp),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
