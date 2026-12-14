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

/// Step 1 of sign-in: ask for the email and send the code.
class SignInEmailPage extends ConsumerStatefulWidget {
  const SignInEmailPage({super.key});

  @override
  ConsumerState<SignInEmailPage> createState() => _SignInEmailPageState();
}

class _SignInEmailPageState extends ConsumerState<SignInEmailPage> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final raw = _controller.text;
    final result = await ref.read(authRepositoryProvider).requestCode(raw, mode: AuthMode.signUp);
    if (!mounted) return;
    switch (result) {
      case Ok<void>():
        setState(() => _busy = false);
        await context.push(Routes.signInCode, extra: normalizeEmail(raw) ?? raw.trim());
      case Err<void>(:final failure):
        setState(() {
          _busy = false;
          _error = failure is ValidationFailure
              ? (failure.fieldErrors['email'] ?? failure.message)
              : failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInEmailTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.lg, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.signInEmailHint, style: Theme.of(context).textTheme.bodyMedium),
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
                FilledButton(onPressed: _busy ? null : _send, child: Text(l10n.signInSendCode)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
