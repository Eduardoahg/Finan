import 'package:finan_app/app/tab_fade.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/theme/motion.dart';
import 'package:finan_app/core/widgets/counting_amount.dart';
import 'package:finan_app/core/widgets/entrance.dart';
import 'package:finan_app/core/widgets/growing.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child, {bool still = false}) => tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: Scaffold(body: child),
          ),
        ),
      ),
    ),
  );

  const half = Duration(milliseconds: 120);

  double opacityOf(WidgetTester tester, Finder parent) => tester
      .widget<FadeTransition>(
        find.descendant(of: parent, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;

  group('CountingAmount', () {
    String shown(WidgetTester tester) => tester.widget<Text>(find.byType(Text)).data!;

    testWidgets('the first value shows at once', (tester) async {
      await show(tester, const CountingAmount(150000, 'DOP'));
      expect(shown(tester), contains('1,500.00'));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a change counts and ends on the exact value', (tester) async {
      await show(tester, const CountingAmount(100000, 'DOP'));
      await show(tester, const CountingAmount(200001, 'DOP'));
      await tester.pump(half);
      expect(shown(tester), isNot(contains('1,000.00')));
      expect(shown(tester), isNot(contains('2,000.01')));
      await tester.pumpAndSettle();
      expect(shown(tester), contains('2,000.01'));
    });

    testWidgets('another currency or no animations: straight to the value', (tester) async {
      await show(tester, const CountingAmount(100000, 'DOP'));
      await show(tester, const CountingAmount(200000, 'USD'));
      expect(shown(tester), contains('2,000.00'));
      await show(tester, const CountingAmount(300000, 'USD'), still: true);
      expect(shown(tester), contains('3,000.00'));
    });

    test('halfway figures are exact integers, also for huge and falling amounts', () {
      expect(CountingAmount.between(0, 1000, 500), 500);
      expect(CountingAmount.between(1000, -1000, 750), -500);
      expect(CountingAmount.between(0, 9007199254740991, 1000), 9007199254740991);
      expect(CountingAmount.between(7, 9007199254740991, 0), 7);
    });
  });

  testWidgets('Entrance fades in and takes taps from the first frame', (tester) async {
    var taps = 0;
    await show(
      tester,
      Entrance(
        order: 3,
        child: TextButton(onPressed: () => taps++, child: const Text('Tocar')),
      ),
    );
    final entrance = find.byType(Entrance);
    expect(opacityOf(tester, entrance), 0);
    await tester.tap(find.text('Tocar'));
    expect(taps, 1);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, entrance), 1);
  });

  testWidgets('no animations: everything is in place on the first frame', (tester) async {
    await show(
      tester,
      const Column(
        children: [
          Entrance(order: 3, child: Text('Tarjeta')),
          GrowingProgressBar(
            percent: 40,
            color: Colors.green,
            backgroundColor: Colors.white,
            minHeight: 6,
          ),
        ],
      ),
      still: true,
    );
    expect(opacityOf(tester, find.byType(Entrance)), 1);
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.4);
  });

  testWidgets('a bar grows, and screen readers get the final figure', (tester) async {
    LinearProgressIndicator bar() => tester.widget(find.byType(LinearProgressIndicator));
    await show(
      tester,
      const GrowingProgressBar(
        percent: 40,
        color: Colors.green,
        backgroundColor: Colors.white,
        minHeight: 6,
      ),
    );
    expect(bar().value, 0);
    expect(bar().semanticsValue, '40%');
    await tester.pumpAndSettle();
    expect(bar().value, 0.4);
  });

  testWidgets('changing tab fades without rebuilding the tab', (tester) async {
    const field = TextField(key: ValueKey('texto'));
    await show(tester, const TabFade(index: 0, child: field));
    final fade = find.byType(TabFade);
    expect(opacityOf(tester, fade), 1);
    await tester.enterText(find.byType(TextField), 'hola');
    await show(tester, const TabFade(index: 1, child: field));
    // Dimmed, never empty.
    expect(opacityOf(tester, fade), 0.35);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, fade), 1);
    expect(find.text('hola'), findsOneWidget);
  });

  test('desktop pages use the soft change; phones keep theirs', () {
    final builders = AppTheme.light().pageTransitionsTheme.builders;
    expect(builders[TargetPlatform.windows], isA<FadeRisePageTransitionsBuilder>());
    expect(
      builders[TargetPlatform.android],
      const PageTransitionsTheme().builders[TargetPlatform.android],
    );
  });
}
