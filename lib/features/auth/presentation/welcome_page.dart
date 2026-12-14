import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';

/// First screen for signed-out users: sign in or create an account.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.lg),
            child: ConstrainedContent(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      // Transparent artwork; the dark variant has a light wordmark.
                      child: Image.asset(
                        Theme.of(context).brightness == Brightness.dark
                            ? 'assets/branding/logo_app_dark.png'
                            : 'assets/branding/logo_app.png',
                        cacheWidth: 512,
                        semanticLabel: l10n.welcomeLogoLabel,
                      ),
                    ),
                  ),
                  const SizedBox(height: Insets.xxl),
                  FilledButton(
                    key: const ValueKey('welcome-sign-in'),
                    onPressed: () => context.push(Routes.signIn),
                    child: Text(l10n.welcomeSignIn),
                  ),
                  const SizedBox(height: Insets.md),
                  OutlinedButton(
                    key: const ValueKey('welcome-sign-up'),
                    onPressed: () => context.push(Routes.signUp),
                    child: Text(l10n.welcomeSignUp),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
