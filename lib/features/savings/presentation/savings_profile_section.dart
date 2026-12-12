import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../domain/interest_engine.dart';
import '../domain/savings_profile.dart';
import '../domain/savings_validator.dart';
import 'cooperative_notice.dart';
import 'savings_labels.dart';

/// Form state of the "Rendimiento" section of the account form. Nothing is
/// saved here: [toDraft] turns it into a validated [SavingsProfileDraft].
class SavingsProfileController extends ChangeNotifier {
  SavingsProfileController({SavingsProfile? profile})
    : hasProfile = profile != null,
      enabled = profile != null,
      institution = profile?.institution ?? SavingsInstitution.bank,
      kind = profile?.kind ?? SavingsKind.demand,
      compounding = profile?.compounding ?? Compounding.monthly,
      dayCount = profile?.dayCount ?? 360,
      lockedUntil = profile?.lockedUntil,
      startOn = profile?.startOn,
      autoRenew = profile?.autoRenew ?? false,
      payout = profile?.payout ?? CertificatePayout.reinvest,
      payoutAccountId = profile?.payoutAccountId,
      rate = TextEditingController(),
      withholding = TextEditingController(
        text: SavingsFormat.percentInput(profile?.withholdingBp ?? 1000),
      ),
      term = TextEditingController(text: '${profile?.termMonths ?? 12}'),
      penalty = TextEditingController(
        text: SavingsFormat.percentInput(profile?.earlyPenaltyBp ?? 0),
      );

  /// The account already has a profile: its rate history is edited from the
  /// account detail ("Nueva tasa desde…"), not here.
  final bool hasProfile;
  bool enabled;
  SavingsInstitution institution;
  SavingsKind kind;
  Compounding compounding;
  int dayCount;
  bool autoRenew;
  CertificatePayout payout;
  String? payoutAccountId;

  /// Null: follow the account's opening date.
  String? rateFrom;
  String? startOn;

  /// Null: a year after the opening date.
  String? lockedUntil;

  final TextEditingController rate;
  final TextEditingController withholding;
  final TextEditingController term;
  final TextEditingController penalty;

  /// Field key -> UI text.
  Map<String, String> errors = const {};

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void setKind(SavingsKind value) => update(() {
    kind = value;
    compounding = SavingsDefaults.forInstitution(institution, value).compounding;
  });

  /// Compounding choices that make sense for [kind].
  List<Compounding> get compoundingOptions => switch (kind) {
    SavingsKind.christmas => const [Compounding.none],
    SavingsKind.certificate => const [
      Compounding.atMaturity,
      Compounding.monthly,
      Compounding.quarterly,
      Compounding.annual,
    ],
    _ => const [Compounding.monthly, Compounding.quarterly, Compounding.annual, Compounding.none],
  };

  static String defaultLockedUntil(String openingDate) => addMonthsClamped(openingDate, 12);

  /// Parses and validates the fields. Returns null and fills [errors] when
  /// something is wrong. [accountId] may be empty for a new account.
  SavingsProfileDraft? toDraft({
    required String accountId,
    required String openingDate,
    required AppLocalizations l10n,
  }) {
    final keys = <String>{};
    final rateBp = hasProfile ? 0 : RateParser.parse(rate.text);
    if (rateBp == null) keys.add('rate');
    final withholdingBp = RateParser.parse(withholding.text);
    if (withholdingBp == null) keys.add('withholding');
    final isCertificate = kind == SavingsKind.certificate;
    final termMonths = int.tryParse(term.text.trim());
    if (isCertificate && termMonths == null) keys.add('term');
    final penaltyBp = penalty.text.trim().isEmpty ? 0 : RateParser.parse(penalty.text);
    if (isCertificate && penaltyBp == null) keys.add('penalty');

    final draft = SavingsProfileDraft(
      accountId: accountId,
      institution: institution,
      kind: kind,
      compounding: compounding,
      dayCount: dayCount,
      withholdingBp: withholdingBp ?? 0,
      lockedUntil: kind == SavingsKind.programmed
          ? (lockedUntil ?? defaultLockedUntil(openingDate))
          : null,
      startOn: isCertificate ? (startOn ?? openingDate) : null,
      termMonths: isCertificate ? termMonths : null,
      autoRenew: isCertificate ? autoRenew : null,
      payout: isCertificate ? payout : null,
      payoutAccountId: isCertificate && payout == CertificatePayout.account
          ? payoutAccountId
          : null,
      earlyPenaltyBp: isCertificate ? penaltyBp : null,
      initialRateBp: rateBp ?? 0,
      initialRateFrom: rateFrom ?? openingDate,
    );
    keys.addAll(
      SavingsValidator.validate(
        draft,
        accountType: AccountType.savings,
        accountOpeningDate: openingDate,
      ).keys,
    );
    // A new account has no id yet: the validator's "same account" check on
    // the payout account can only match the empty placeholder.
    if (isCertificate && payout == CertificatePayout.account && payoutAccountId == null) {
      keys.add('payoutAccount');
    }
    errors = {for (final k in keys) k: l10n.savingsError(k)};
    notifyListeners();
    return keys.isEmpty ? draft : null;
  }

  /// Shows errors returned by the repository.
  void showErrors(Map<String, String> fieldErrors, AppLocalizations l10n) => update(() {
    errors = {for (final k in fieldErrors.keys) k: l10n.savingsError(k)};
  });

  @override
  void dispose() {
    for (final c in [rate, withholding, term, penalty]) {
      c.dispose();
    }
    super.dispose();
  }
}

/// "Rendimiento" fields of the account form for `savings` accounts.
class SavingsProfileSection extends ConsumerWidget {
  const SavingsProfileSection({
    super.key,
    required this.controller,
    required this.openingDate,
    required this.currencyCode,
    this.accountId,
  });

  final SavingsProfileController controller;

  /// The account's currency as chosen in the form: a certificate pays its
  /// interest only to an account in this currency.
  final String currencyCode;

  /// The account's opening date as typed in the form (`YYYY-MM-DD`).
  final String openingDate;
  final String? accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final accounts = ref.watch(accountsProvider()).value ?? const <AccountWithBalance>[];
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final e = c.errors;
        final isCertificate = c.kind == SavingsKind.certificate;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel(l10n.savingsSection),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.savingsEnable),
              subtitle: Text(l10n.savingsEnableHint),
              value: c.enabled,
              onChanged: (v) => c.update(() => c.enabled = v),
            ),
            if (c.enabled) ...[
              formGap,
              DropdownButtonFormField<SavingsInstitution>(
                isExpanded: true,
                initialValue: c.institution,
                decoration: InputDecoration(labelText: l10n.savingsInstitution),
                items: [
                  for (final i in SavingsInstitution.values)
                    DropdownMenuItem(value: i, child: Text(l10n.institutionLabel(i))),
                ],
                onChanged: (i) => c.update(() => c.institution = i ?? c.institution),
              ),
              if (c.institution == SavingsInstitution.cooperative) ...[
                const SizedBox(height: Insets.sm),
                const CooperativeNotice(),
              ],
              formGap,
              DropdownButtonFormField<SavingsKind>(
                isExpanded: true,
                initialValue: c.kind,
                decoration: InputDecoration(labelText: l10n.savingsKind),
                items: [
                  for (final k in SavingsKind.values)
                    DropdownMenuItem(value: k, child: Text(l10n.kindLabel(k))),
                ],
                onChanged: (k) => c.setKind(k ?? c.kind),
              ),
              if (c.kind == SavingsKind.christmas) _hint(context, l10n.savingsChristmasHint),
              if (c.kind == SavingsKind.contributions)
                _hint(context, l10n.savingsContributionsHint),
              formGap,
              if (c.hasProfile)
                _hint(context, l10n.savingsRateEditHint)
              else ...[
                _percentField(c.rate, l10n.savingsRate, e['rate'], hint: l10n.savingsRateHint),
                formGap,
                DateField(
                  label: l10n.savingsRateFrom,
                  value: LocalDates.parse(c.rateFrom ?? openingDate),
                  errorText: e['rateFrom'],
                  onChanged: (d) => c.update(() => c.rateFrom = LocalDates.format(d)),
                ),
              ],
              formGap,
              DropdownButtonFormField<Compounding>(
                key: ValueKey('compounding-${c.kind}'),
                isExpanded: true,
                initialValue: c.compoundingOptions.contains(c.compounding)
                    ? c.compounding
                    : c.compoundingOptions.first,
                decoration: InputDecoration(
                  labelText: l10n.savingsCompounding,
                  errorText: e['compounding'],
                ),
                items: [
                  for (final o in c.compoundingOptions)
                    DropdownMenuItem(value: o, child: Text(l10n.compoundingLabel(o))),
                ],
                onChanged: (o) => c.update(() => c.compounding = o ?? c.compounding),
              ),
              formGap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: c.dayCount,
                      decoration: InputDecoration(
                        labelText: l10n.savingsDayCount,
                        errorText: e['dayCount'],
                      ),
                      items: [
                        for (final d in const [360, 365])
                          DropdownMenuItem(value: d, child: Text(l10n.savingsDayCountValue(d))),
                      ],
                      onChanged: (d) => c.update(() => c.dayCount = d ?? c.dayCount),
                    ),
                  ),
                  const SizedBox(width: Insets.md),
                  Expanded(
                    child: _percentField(c.withholding, l10n.savingsWithholding, e['withholding']),
                  ),
                ],
              ),
              if (c.kind == SavingsKind.programmed) ...[
                formGap,
                DateField(
                  label: l10n.savingsLockedUntil,
                  value: LocalDates.parse(
                    c.lockedUntil ?? SavingsProfileController.defaultLockedUntil(openingDate),
                  ),
                  errorText: e['lockedUntil'],
                  onChanged: (d) => c.update(() => c.lockedUntil = LocalDates.format(d)),
                ),
              ],
              if (isCertificate) ..._certificateFields(context, c, accounts),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _certificateFields(
    BuildContext context,
    SavingsProfileController c,
    List<AccountWithBalance> accounts,
  ) {
    final l10n = context.l10n;
    final e = c.errors;
    final payoutOptions = [
      for (final a in accounts)
        if (a.account.id != accountId && a.account.currencyCode == currencyCode) a.account,
    ];
    return [
      formGap,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DateField(
              label: l10n.savingsCertStartOn,
              value: LocalDates.parse(c.startOn ?? openingDate),
              errorText: e['startOn'],
              onChanged: (d) => c.update(() => c.startOn = LocalDates.format(d)),
            ),
          ),
          const SizedBox(width: Insets.md),
          Expanded(
            child: TextField(
              controller: c.term,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              decoration: InputDecoration(labelText: l10n.savingsCertTerm, errorText: e['term']),
            ),
          ),
        ],
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.savingsCertAutoRenew),
        value: c.autoRenew,
        onChanged: (v) => c.update(() => c.autoRenew = v),
      ),
      Text(l10n.savingsCertPayout, style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: Insets.sm),
      SegmentedButton<CertificatePayout>(
        segments: [
          ButtonSegment(
            value: CertificatePayout.reinvest,
            label: Text(l10n.savingsCertPayoutReinvest),
          ),
          ButtonSegment(
            value: CertificatePayout.account,
            label: Text(l10n.savingsCertPayoutAccount),
          ),
        ],
        selected: {c.payout},
        showSelectedIcon: false,
        onSelectionChanged: (s) => c.update(() => c.payout = s.first),
      ),
      if (c.payout == CertificatePayout.account) ...[
        formGap,
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: payoutOptions.any((a) => a.id == c.payoutAccountId)
              ? c.payoutAccountId
              : null,
          decoration: InputDecoration(
            labelText: l10n.savingsCertPayoutAccountField,
            errorText: e['payoutAccount'],
          ),
          items: [
            for (final a in payoutOptions)
              DropdownMenuItem(
                value: a.id,
                child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => c.update(() => c.payoutAccountId = id),
        ),
      ],
      formGap,
      _percentField(
        c.penalty,
        l10n.savingsCertPenalty,
        e['penalty'],
        helper: l10n.savingsCertPenaltyHint,
      ),
    ];
  }

  Widget _percentField(
    TextEditingController controller,
    String label,
    String? error, {
    String? hint,
    String? helper,
  }) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
      LengthLimitingTextInputFormatter(8),
    ],
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      errorText: error,
      errorMaxLines: 2,
      suffixText: '%',
    ),
  );

  Widget _hint(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: Insets.sm),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}
