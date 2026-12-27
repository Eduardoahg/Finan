import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../l10n/l10n.dart';
import '../../savings/domain/savings_profile.dart';
import '../../savings/presentation/savings_profile_section.dart';
import '../../savings/providers.dart';
import '../../settings/providers.dart';
import '../domain/account.dart';
import '../providers.dart';
import 'account_visuals.dart';

/// Create (no [accountId]) or edit an account.
class AccountFormPage extends ConsumerWidget {
  const AccountFormPage({super.key, this.accountId});

  final String? accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider).value;
    if (settings == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final id = accountId;
    if (id == null) {
      return _AccountForm(initial: null, currencies: settings.enabledCurrencies);
    }
    final existing = ref.watch(accountProvider(id));
    final profile = ref.watch(savingsProfileProvider(id));
    if (!profile.hasValue && !profile.hasError) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return existing.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(body: Center(child: Text(context.l10n.accountLoadError))),
      data: (a) => a == null
          ? Scaffold(body: Center(child: Text(context.l10n.accountNotFound)))
          : _AccountForm(
              initial: a.account,
              currencies: settings.enabledCurrencies,
              profile: profile.value,
            ),
    );
  }
}

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({required this.initial, required this.currencies, this.profile});

  final Account? initial;
  final List<String> currencies;

  /// The account's savings profile when editing, if it has one.
  final SavingsProfile? profile;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  static const _formatter = MoneyFormatter();

  late AccountType _type;
  late String _currencyCode;
  late DateTime _openingDate;
  late String _colorToken;
  String? _icon;
  late bool _includeInNetWorth;
  late bool _mainWallet;
  late final TextEditingController _name;
  late final TextEditingController _opening;
  late final TextEditingController _limit;
  late final TextEditingController _statementDay;
  late final TextEditingController _dueDay;
  late final TextEditingController _institution;
  late final TextEditingController _last4;
  late final SavingsProfileController _savings;
  Map<String, String> _errors = const {};
  bool _saving = false;

  /// Set once the account is created, so a retry after a failed profile
  /// save edits it instead of creating a duplicate.
  Account? _saved;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final a = widget.initial;
    _type = a?.type ?? AccountType.checking;
    _currencyCode = a?.currencyCode ?? widget.currencies.first;
    _openingDate = a?.openingDate ?? DateTime.now();
    _colorToken = a?.colorToken ?? 'forest';
    _icon = a?.icon;
    _includeInNetWorth = a?.includeInNetWorth ?? true;
    _mainWallet = a?.isMainWallet ?? false;
    _name = TextEditingController(text: a?.name ?? '');
    final currency = Currency.of(_currencyCode);
    final opening = a?.openingBalanceMinor ?? 0;
    // Credit cards show debt as a positive number.
    final shownOpening = (a?.isCreditCard ?? false) ? -opening : opening;
    _opening = TextEditingController(
      text: a == null || opening == 0 ? '' : _formatter.toEditableText(shownOpening, currency),
    );
    _limit = TextEditingController(
      text: a?.creditLimitMinor == null
          ? ''
          : _formatter.toEditableText(a!.creditLimitMinor!, currency),
    );
    _statementDay = TextEditingController(text: a?.statementDay?.toString() ?? '');
    _dueDay = TextEditingController(text: a?.paymentDueDay?.toString() ?? '');
    _institution = TextEditingController(text: a?.institution ?? '');
    _last4 = TextEditingController(text: a?.last4 ?? '');
    _savings = SavingsProfileController(profile: widget.profile);
  }

  @override
  void dispose() {
    for (final c in [_name, _opening, _limit, _statementDay, _dueDay, _institution, _last4]) {
      c.dispose();
    }
    _savings.dispose();
    super.dispose();
  }

  /// Choosing a main wallet only makes sense among several.
  bool _hasOtherWallets(List<AccountWithBalance> accounts) =>
      _type == AccountType.cash &&
      !(widget.initial?.isArchived ?? false) &&
      accounts.any(
        (a) =>
            a.account.type == AccountType.cash &&
            a.account.currencyCode == _currencyCode &&
            a.account.id != (_saved ?? widget.initial)?.id,
      );

  /// Returns false (with the error shown) when it fails.
  Future<bool> _saveMainWallet(Account saved) async {
    if (!_hasOtherWallets(ref.read(accountsProvider()).value ?? const [])) return true;
    // Also when it was main already: another wallet of a new currency may be.
    if (!_mainWallet && !saved.isMainWallet) return true;
    final r = await ref.read(accountRepositoryProvider).setMainWallet(saved.id, main: _mainWallet);
    if (!mounted) return false;
    if (r case Err(:final failure)) {
      setState(() => _saving = false);
      handleFailure(context, failure);
      return false;
    }
    return true;
  }

  Future<void> _save() async {
    final currency = Currency.of(_currencyCode);
    final errors = <String, String>{};
    final isCard = _type == AccountType.creditCard;

    var opening = 0;
    if (_opening.text.trim().isNotEmpty) {
      final parsed = MoneyParser.parse(_opening.text, currency, allowNegative: !isCard);
      if (parsed.isOk) {
        opening = isCard ? -parsed.value! : parsed.value!;
      } else {
        errors['openingBalance'] = parsed.message!;
      }
    }
    int? limit;
    int? statementDay;
    int? dueDay;
    if (isCard) {
      if (_limit.text.trim().isNotEmpty) {
        final parsed = MoneyParser.parse(_limit.text, currency);
        parsed.isOk ? limit = parsed.value : errors['creditLimit'] = parsed.message!;
      }
      statementDay = int.tryParse(_statementDay.text.trim());
      dueDay = int.tryParse(_dueDay.text.trim());
    }
    final withYield = _type == AccountType.savings && _savings.enabled;
    SavingsProfileDraft? yieldDraft;
    if (withYield) {
      yieldDraft = _savings.toDraft(
        accountId: (_saved ?? widget.initial)?.id ?? '',
        openingDate: LocalDates.format(_openingDate),
        l10n: context.l10n,
      );
    }
    if (errors.isNotEmpty || (withYield && yieldDraft == null)) {
      setState(() => _errors = errors);
      return;
    }

    final base = _saved ?? widget.initial;
    final account = Account(
      id: base?.id ?? '',
      name: _name.text,
      type: _type,
      currencyCode: _currencyCode,
      openingBalanceMinor: opening,
      openingDate: _openingDate,
      creditLimitMinor: limit,
      statementDay: statementDay,
      paymentDueDay: dueDay,
      institution: _institution.text,
      last4: _last4.text,
      colorToken: _colorToken,
      icon: _icon,
      includeInNetWorth: _includeInNetWorth,
      isArchived: base?.isArchived ?? false,
      // Only a cash account can be the main wallet.
      sortOrder: (base?.isMainWallet ?? false) && _type != AccountType.cash
          ? 0
          : base?.sortOrder ?? 0,
    );

    setState(() => _saving = true);
    final result = await ref.read(accountRepositoryProvider).save(account);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        _saved = value;
        if (!await _saveYield(value.id, yieldDraft)) return;
        if (!mounted || !await _saveMainWallet(value)) return;
        if (!mounted) return;
        setState(() => _saving = false);
        context.pop();
        showMessage(context, _isEdit ? context.l10n.accountUpdated : context.l10n.accountCreated);
      case Err(:final failure):
        setState(() {
          _saving = false;
          _errors = handleFailure(context, failure);
        });
    }
  }

  /// Saves the yield profile ([draft]) or removes the one the account had.
  /// Returns false (with the errors shown) when it fails.
  Future<bool> _saveYield(String accountId, SavingsProfileDraft? draft) async {
    final repo = ref.read(savingsRepositoryProvider);
    final Result<Object?>? result;
    if (draft != null) {
      result = await repo.saveProfile(draft.copyWith(accountId: accountId));
    } else if (widget.profile != null) {
      result = await repo.deleteProfile(accountId);
    } else {
      result = null;
    }
    if (!mounted) return false;
    if (result case Err(:final failure)) {
      setState(() => _saving = false);
      final fieldErrors = handleFailure(context, failure);
      // A new account is already saved at this point: say so, so the user
      // knows only the yield is missing.
      if (!_isEdit) showMessage(context, context.l10n.savingsAccountCreatedYieldFailed);
      _savings.showErrors(fieldErrors, context.l10n);
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isCard = _type == AccountType.creditCard;
    final currency = Currency.of(_currencyCode);
    final currencies = {...widget.currencies, _currencyCode}.toList();
    final types = {...AccountType.userCreatable, _type}.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? context.l10n.accountEditTitle : context.l10n.accountNewTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  autofocus: !_isEdit,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: context.l10n.commonName,
                    hintText: context.l10n.accountNameHint,
                    errorText: _errors['name'],
                    counterText: '',
                  ),
                ),
                formGap,
                DropdownButtonFormField<AccountType>(
                  isExpanded: true,
                  initialValue: _type,
                  decoration: InputDecoration(
                    labelText: context.l10n.commonType,
                    errorText: _errors['type'],
                  ),
                  items: [for (final t in types) DropdownMenuItem(value: t, child: Text(t.label))],
                  onChanged: (t) => setState(() => _type = t ?? _type),
                ),
                formGap,
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _currencyCode,
                  decoration: InputDecoration(
                    labelText: context.l10n.commonCurrency,
                    errorText: _errors['currency'],
                    helperText: context.l10n.accountCurrencyHelp,
                  ),
                  items: [
                    for (final code in currencies)
                      DropdownMenuItem(
                        value: code,
                        child: Text('$code · ${Currency.tryParse(code)?.name ?? code}'),
                      ),
                  ],
                  onChanged: (c) => setState(() => _currencyCode = c ?? _currencyCode),
                ),
                formGap,
                AmountField(
                  controller: _opening,
                  currency: currency,
                  allowNegative: !isCard,
                  label: isCard
                      ? context.l10n.accountCurrentDebt
                      : context.l10n.accountOpeningBalance,
                  helperText: isCard
                      ? context.l10n.accountDebtHelp
                      : context.l10n.accountOpeningHelp,
                  errorText: _errors['openingBalance'],
                ),
                formGap,
                DateField(
                  label: context.l10n.accountOpeningDate,
                  value: _openingDate,
                  onChanged: (d) => setState(() => _openingDate = d),
                ),
                if (_type == AccountType.savings)
                  SavingsProfileSection(
                    controller: _savings,
                    openingDate: LocalDates.format(_openingDate),
                    currencyCode: _currencyCode,
                    accountId: (_saved ?? widget.initial)?.id,
                  ),
                if (isCard) ...[
                  SectionLabel(context.l10n.accountCreditCard),
                  AmountField(
                    controller: _limit,
                    currency: currency,
                    label: context.l10n.accountCreditLimit,
                    errorText: _errors['creditLimit'],
                  ),
                  formGap,
                  Row(
                    children: [
                      Expanded(
                        child: _dayField(
                          _statementDay,
                          context.l10n.accountStatementDay,
                          'statementDay',
                        ),
                      ),
                      const SizedBox(width: Insets.md),
                      Expanded(
                        child: _dayField(_dueDay, context.l10n.accountPaymentDay, 'paymentDueDay'),
                      ),
                    ],
                  ),
                ],
                SectionLabel(context.l10n.accountOptionalDetails),
                TextField(
                  controller: _institution,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: context.l10n.accountInstitution,
                    errorText: _errors['institution'],
                    counterText: '',
                  ),
                ),
                formGap,
                TextField(
                  controller: _last4,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: context.l10n.accountLast4,
                    helperText: context.l10n.accountLast4Help,
                    errorText: _errors['last4'],
                    counterText: '',
                  ),
                ),
                SectionLabel(context.l10n.commonColor),
                ColorTokenPicker(
                  value: _colorToken,
                  onChanged: (t) => setState(() => _colorToken = t),
                ),
                formGap,
                IconField(
                  value: _icon,
                  color: context.finanColors.token(_colorToken),
                  original: accountTypeIcon(_type),
                  onChanged: (icon) => setState(() => _icon = icon),
                ),
                formGap,
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.accountIncludeInNetWorth),
                  value: _includeInNetWorth,
                  onChanged: (v) => setState(() => _includeInNetWorth = v),
                ),
                if (_hasOtherWallets(ref.watch(accountsProvider()).value ?? const []))
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.accountMainWallet),
                    subtitle: Text(context.l10n.accountMainWalletHelp),
                    value: _mainWallet,
                    onChanged: (v) => setState(() => _mainWallet = v),
                  ),
                const SizedBox(height: Insets.xl),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _isEdit ? context.l10n.commonSaveChanges : context.l10n.actionCreateAccount,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayField(TextEditingController controller, String label, String key) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
    decoration: InputDecoration(labelText: label, errorText: _errors[key], hintText: '1–31'),
  );
}
