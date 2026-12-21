import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/inbox/presentation/notification_settings_page.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_notification_capture.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, FakeNotificationCapture fake) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationCaptureProvider.overrideWithValue(fake)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const NotificationSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('settings without access shows the give access button', (tester) async {
    final fake = FakeNotificationCapture(granted: false);
    await pumpPage(tester, fake);

    expect(find.text('Acceso del sistema: falta'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Dar acceso'));
    await tester.pumpAndSettle();
    expect(fake.openCalls, 1);
    expect(find.textContaining('Permitir ajustes restringidos'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Abrir información de la app'));
    await tester.pumpAndSettle();
    expect(fake.appInfoCalls, 1);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });

  testWidgets('with access, ticking an app saves the config', (tester) async {
    final fake = FakeNotificationCapture();
    await pumpPage(tester, fake);

    expect(find.text('Acceso del sistema: dado'), findsOneWidget);
    await tester.tap(find.text('Popular'));
    await tester.pumpAndSettle();

    expect(fake.configs.last.enabled, isTrue);
    expect(fake.configs.last.packages, {'com.example.popular'});
  });

  testWidgets('turning it off clears the queue and offers Android settings', (tester) async {
    final fake = FakeNotificationCapture(enabled: true, packages: {'com.example.popular'});
    await pumpPage(tester, fake);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(fake.configs.last.enabled, isFalse);
    expect(fake.clearCalls, 1);
    expect(find.textContaining('Apagado'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Abrir ajustes de Android'));
    await tester.pumpAndSettle();
    expect(fake.openCalls, 1);
  });

  testWidgets('the app list loads once and the search filters it in memory', (tester) async {
    final fake = FakeNotificationCapture();
    await pumpPage(tester, fake);

    await tester.enterText(find.byType(TextField), 'mens');
    await tester.pumpAndSettle();
    expect(find.text('Mensajes'), findsOneWidget);
    expect(find.text('Popular'), findsNothing);
    expect(fake.listCalls, 1);
  });

  testWidgets('status refreshes when the app returns to the foreground', (tester) async {
    final fake = FakeNotificationCapture(granted: false);
    await pumpPage(tester, fake);
    expect(find.text('Acceso del sistema: falta'), findsOneWidget);

    fake.granted = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Acceso del sistema: dado'), findsOneWidget);
  });
}
