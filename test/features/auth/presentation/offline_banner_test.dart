import 'dart:async';

import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/auth/presentation/offline_banner.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _copy =
    'Sin conexión. Tus datos se guardan en este dispositivo y se subirán cuando vuelva la conexión.';

Future<void> _pump(WidgetTester tester, {required bool cloud, required bool online}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cloudEnabledProvider.overrideWithValue(cloud),
        onlineProvider.overrideWith((ref) => Stream.value(online)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const OfflineBanner(child: Text('contenido')),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('shows banner when cloud on and offline', (tester) async {
    await _pump(tester, cloud: true, online: false);
    expect(find.text(_copy), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(find.text('contenido'), findsOneWidget);
  });

  testWidgets('no banner when online', (tester) async {
    await _pump(tester, cloud: true, online: true);
    expect(find.text(_copy), findsNothing);
    expect(find.text('contenido'), findsOneWidget);
  });

  testWidgets('child keeps its state when the banner toggles', (tester) async {
    final online = StreamController<bool>();
    addTearDown(online.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cloudEnabledProvider.overrideWithValue(true),
          onlineProvider.overrideWith((ref) => online.stream),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const OfflineBanner(child: Scaffold(body: TextField())),
        ),
      ),
    );
    online.add(true);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'borrador');

    online.add(false);
    await tester.pump();
    expect(find.text(_copy), findsOneWidget);
    expect(find.text('borrador'), findsOneWidget);

    online.add(true);
    await tester.pump();
    expect(find.text(_copy), findsNothing);
    expect(find.text('borrador'), findsOneWidget);
  });

  testWidgets('no banner when cloud is off', (tester) async {
    await _pump(tester, cloud: false, online: false);
    expect(find.text(_copy), findsNothing);
    expect(find.byIcon(Icons.cloud_off), findsNothing);
  });
}
