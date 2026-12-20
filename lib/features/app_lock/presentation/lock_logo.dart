import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';

class LockLogo extends StatelessWidget {
  const LockLogo({super.key});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 140),
    child: Image.asset(
      Theme.of(context).brightness == Brightness.dark
          ? 'assets/branding/logo_app_dark.png'
          : 'assets/branding/logo_app.png',
      cacheWidth: 512,
      semanticLabel: context.l10n.welcomeLogoLabel,
    ),
  );
}
