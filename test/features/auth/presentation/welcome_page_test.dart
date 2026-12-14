import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<String> _logoAsset(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const WelcomePage(),
    ),
  );
  final image = tester.widget<Image>(find.byType(Image));
  final provider = image.image as ResizeImage;
  return (provider.imageProvider as AssetImage).assetName;
}

void main() {
  testWidgets('light theme shows the transparent logo', (tester) async {
    expect(await _logoAsset(tester, AppTheme.light()), 'assets/branding/logo_app.png');
  });

  testWidgets('dark theme shows the logo with a light wordmark', (tester) async {
    expect(await _logoAsset(tester, AppTheme.dark()), 'assets/branding/logo_app_dark.png');
  });
}
