import 'dart:async';

import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/domain/savings_repository.dart';
import 'package:finan_app/features/savings/presentation/certificate_card.dart';
import 'package:finan_app/features/savings/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _unavailable = 'No se pudo calcular el certificado. Revisa su fecha de inicio y su plazo.';

final _account = Account(
  id: 'c',
  name: 'Certificado',
  type: AccountType.savings,
  currencyCode: 'DOP',
  openingBalanceMinor: 10000000,
  openingDate: DateTime(2026),
);

const _profile = SavingsProfile(
  id: 'p',
  accountId: 'c',
  institution: SavingsInstitution.bank,
  kind: SavingsKind.certificate,
  compounding: Compounding.atMaturity,
  startOn: '2026-06-10',
  termMonths: 12,
  maturityOn: '2027-06-10',
  autoRenew: false,
  payout: CertificatePayout.reinvest,
  earlyPenaltyBp: 0,
);

Future<void> _pump(
  WidgetTester tester, {
  required Stream<List<SavingsRate>> rates,
  required Stream<AccountActivity> activity,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        savingsProfileProvider('c').overrideWith((ref) => Stream.value(_profile)),
        savingsRatesProvider('c').overrideWith((ref) => rates),
        savingsActivityProvider('c', '2026-06-10').overrideWith((ref) => activity),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: CertificateCard(account: _account, profile: _profile),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// Unmounts the scope so no subscription outlives the test.
Future<void> _unmount(WidgetTester tester) => tester.pumpWidget(const SizedBox());

void main() {
  testWidgets('spinner while the inputs load', (tester) async {
    final rates = StreamController<List<SavingsRate>>();
    final activity = StreamController<AccountActivity>();
    await _pump(tester, rates: rates.stream, activity: activity.stream);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(_unavailable), findsNothing);
    await _unmount(tester);
    unawaited(rates.close());
    unawaited(activity.close());
  });

  testWidgets('a failed input shows the unavailable state, not a spinner', (tester) async {
    final activity = StreamController<AccountActivity>();
    await _pump(tester, rates: Stream.error(StateError('db')), activity: activity.stream);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(_unavailable), findsOneWidget);
    await _unmount(tester);
    unawaited(activity.close());
  });
}
