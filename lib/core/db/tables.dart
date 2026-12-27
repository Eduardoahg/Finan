// Drift's documented pattern for column CHECK constraints references the
// column getter inside its own definition; it is evaluated by the code
// generator, not at runtime, so the lint is a false positive here.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

/// Columns shared by every table that will sync with Supabase (Phase 4).
///
/// Times are UTC milliseconds since epoch. `deletedAt` is a tombstone:
/// rows are never physically deleted by the app.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get serverUpdatedAt => integer().nullable()();

  /// 0 = synced, 1 = pending upload, 2 = rejected by the server. Local only.
  IntColumn get syncState => integer().withDefault(const Constant(1))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('UserSettingsRow')
class UserSettings extends Table with SyncColumns {
  TextColumn get baseCurrency => text().withLength(min: 3, max: 3)();

  /// JSON array of ISO-4217 codes.
  TextColumn get secondaryCurrencies => text().withDefault(const Constant('[]'))();
  TextColumn get locale => text().withDefault(const Constant('es'))();
  IntColumn get firstDayOfWeek => integer().withDefault(const Constant(1))();
  TextColumn get themeMode => text()
      .withDefault(const Constant('system'))
      .check(themeMode.isIn(const ['system', 'light', 'dark']))();

  /// Customs-exempt threshold for online purchases, in USD minor units.
  IntColumn get customsThresholdMinor => integer()
      .withDefault(const Constant(20000))
      .check(customsThresholdMinor.isBiggerOrEqualValue(0))();

  /// Customs ITBIS rate in basis points (18 % = 1800).
  IntColumn get customsItbisBp =>
      integer().withDefault(const Constant(1800)).check(customsItbisBp.isBetweenValues(0, 10000))();

  /// Customs duty rate in basis points (20 % = 2000).
  IntColumn get customsDutyBp =>
      integer().withDefault(const Constant(2000)).check(customsDutyBp.isBetweenValues(0, 10000))();

  /// Accent color and home cards, as JSON; null = never chosen. Untrusted:
  /// it is validated when read.
  TextColumn get appearance => text().withLength(max: 2000).nullable()();
}

@DataClassName('AccountRow')
@TableIndex(name: 'idx_accounts_type', columns: {#type})
class Accounts extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get type => text().check(
    type.isIn(const [
      'cash',
      'checking',
      'savings',
      'creditCard',
      'investment',
      'piggyBank',
      'loanPayable',
      'loanReceivable',
    ]),
  )();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();

  /// Signed. For credit cards a negative value means debt.
  IntColumn get openingBalanceMinor => integer().withDefault(const Constant(0))();

  /// Local date `YYYY-MM-DD`.
  TextColumn get openingDate => text()();
  IntColumn get creditLimitMinor => integer().nullable()();
  IntColumn get statementDay => integer().nullable().check(statementDay.isBetweenValues(1, 31))();
  IntColumn get paymentDueDay => integer().nullable().check(paymentDueDay.isBetweenValues(1, 31))();
  TextColumn get institution => text().withLength(max: 80).nullable()();

  /// Only the last 4 digits; never a full account or card number.
  TextColumn get last4 => text().withLength(min: 4, max: 4).nullable()();
  TextColumn get colorToken => text().withDefault(const Constant('forest'))();
  TextColumn get icon => text().nullable()();
  BoolColumn get includeInNetWorth => boolean().withDefault(const Constant(true))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
    'CHECK (credit_limit_minor IS NULL OR credit_limit_minor >= 0)',
  ];
}

@DataClassName('CategoryRow')
@TableIndex(name: 'idx_categories_kind', columns: {#kind})
class Categories extends Table with SyncColumns {
  TextColumn get parentId => text().nullable().references(Categories, #id)();
  TextColumn get kind => text().check(kind.isIn(const ['income', 'expense']))();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get icon => text().nullable()();
  TextColumn get colorToken => text().withDefault(const Constant('slate'))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('CounterpartyRow')
class Counterparties extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get type =>
      text().check(type.isIn(const ['merchant', 'payer', 'person', 'institution']))();
  TextColumn get notes => text().withLength(max: 500).nullable()();
}

@DataClassName('IncomeSourceRow')
class IncomeSources extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get kind => text().check(
    kind.isIn(const [
      'salary',
      'rental',
      'freelance',
      'sales',
      'commission',
      'dividend',
      'interest',
      'refund',
      'gift',
      'other',
    ]),
  )();
  TextColumn get defaultPayerId => text().nullable().references(Counterparties, #id)();
  TextColumn get defaultAccountId => text().nullable().references(Accounts, #id)();
  TextColumn get defaultCategoryId => text().nullable().references(Categories, #id)();
  TextColumn get notes => text().withLength(max: 500).nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
}

@DataClassName('TagRow')
class Tags extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get colorToken => text().withDefault(const Constant('slate'))();
}

@DataClassName('TransactionRow')
@TableIndex(name: 'idx_tx_account_date', columns: {#accountId, #occurredOn})
@TableIndex(name: 'idx_tx_to_account', columns: {#toAccountId})
@TableIndex(name: 'idx_tx_kind_date', columns: {#kind, #occurredOn})
@TableIndex(name: 'idx_tx_category', columns: {#categoryId})
@TableIndex(name: 'idx_tx_sync', columns: {#syncState})
@TableIndex(name: 'idx_tx_loan', columns: {#loanId})
@TableIndex(
  name: 'idx_tx_recurring_occurrence',
  columns: {#recurringRuleId, #recurringDueOn},
  unique: true,
)
class Transactions extends Table with SyncColumns {
  TextColumn get kind =>
      text().check(kind.isIn(const ['income', 'expense', 'transfer', 'adjustment']))();
  TextColumn get status => text()
      .withDefault(const Constant('cleared'))
      .check(status.isIn(const ['cleared', 'pending']))();
  IntColumn get occurredAt => integer()();

  /// Local date `YYYY-MM-DD`; key for reports.
  TextColumn get occurredOn => text()();
  @ReferenceName('outgoingTransactions')
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Positive, except for `adjustment` where it is signed and non-zero.
  IntColumn get amountMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  @ReferenceName('incomingTransactions')
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  IntColumn get toAmountMinor => integer().nullable()();
  TextColumn get toCurrencyCode => text().withLength(min: 3, max: 3).nullable()();

  /// Rate transaction currency → base currency, × 10^8, frozen at creation.
  IntColumn get fxRateE8 => integer()();

  /// Amount in base currency, frozen at creation.
  IntColumn get baseAmountMinor => integer()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get incomeSourceId => text().nullable().references(IncomeSources, #id)();
  TextColumn get counterpartyId => text().nullable().references(Counterparties, #id)();
  TextColumn get paymentMethod => text().nullable().check(
    paymentMethod.isIn(const [
      'cash',
      'debitCard',
      'creditCard',
      'bankTransfer',
      'check',
      'mobile',
      'other',
    ]),
  )();
  TextColumn get description => text().withLength(max: 120).withDefault(const Constant(''))();
  TextColumn get note => text().withLength(max: 1000).nullable()();
  TextColumn get receiptRef => text().nullable()();
  TextColumn get origin => text()
      .withDefault(const Constant('manual'))
      .check(
        origin.isIn(const [
          'manual',
          'recurring',
          'importCsv',
          'importJson',
          'paste',
          'email',
          'ai',
        ]),
      )();
  TextColumn get externalRef => text().nullable()();
  TextColumn get recurringRuleId => text().nullable()();

  /// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
  /// The unique index includes soft-deleted rows, so a deleted generated
  /// transaction is never generated again.
  TextColumn get recurringDueOn => text().nullable()();
  TextColumn get loanId => text().nullable().references(Loans, #id)();

  /// Online purchase this row belongs to (see `idx_tx_purchase_role` in `indexes.drift`).
  TextColumn get onlinePurchaseId => text().nullable().references(OnlinePurchases, #id)();
  TextColumn get purchaseRole =>
      text().nullable().check(purchaseRole.isIn(const ['product', 'courier', 'taxes']))();

  @override
  List<String> get customConstraints => [
    "CHECK ((kind = 'adjustment' AND amount_minor <> 0) OR "
        "(kind <> 'adjustment' AND amount_minor > 0))",
    "CHECK ((kind = 'transfer' AND to_account_id IS NOT NULL "
        'AND to_account_id <> account_id AND to_amount_minor > 0 '
        'AND to_currency_code IS NOT NULL) OR '
        "(kind <> 'transfer' AND to_account_id IS NULL "
        'AND to_amount_minor IS NULL))',
    "CHECK (income_source_id IS NULL OR kind = 'income')",
    'CHECK (fx_rate_e8 > 0)',
    'CHECK ((online_purchase_id IS NULL) = (purchase_role IS NULL))',
  ];
}

@DataClassName('TransactionTagRow')
@TableIndex(name: 'idx_tx_tags_tx', columns: {#transactionId})
class TransactionTags extends Table with SyncColumns {
  TextColumn get transactionId => text().references(Transactions, #id)();
  TextColumn get tagId => text().references(Tags, #id)();
}

@DataClassName('ExchangeRateRow')
@TableIndex(name: 'idx_fx_pair_date', columns: {#fromCurrency, #toCurrency, #effectiveOn})
class ExchangeRates extends Table with SyncColumns {
  TextColumn get fromCurrency => text().withLength(min: 3, max: 3)();
  TextColumn get toCurrency => text().withLength(min: 3, max: 3)();
  IntColumn get rateE8 => integer().check(rateE8.isBiggerThanValue(0))();
  TextColumn get effectiveOn => text()();
  TextColumn get source =>
      text().withDefault(const Constant('manual')).check(source.isIn(const ['manual', 'import']))();
}

@DataClassName('RecurringRuleRow')
@TableIndex(name: 'idx_rules_due', columns: {#status, #nextDueOn})
class RecurringRules extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get kind => text().check(kind.isIn(const ['income', 'expense', 'transfer']))();
  @ReferenceName('outgoingRules')
  TextColumn get accountId => text().references(Accounts, #id)();
  @ReferenceName('incomingRules')
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  IntColumn get amountMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get toAmountMinor => integer().nullable()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get incomeSourceId => text().nullable().references(IncomeSources, #id)();
  TextColumn get counterpartyId => text().nullable().references(Counterparties, #id)();
  TextColumn get paymentMethod => text().nullable().check(
    paymentMethod.isIn(const [
      'cash',
      'debitCard',
      'creditCard',
      'bankTransfer',
      'check',
      'mobile',
      'other',
    ]),
  )();
  TextColumn get description => text().withLength(max: 120).withDefault(const Constant(''))();
  TextColumn get note => text().withLength(max: 1000).nullable()();
  TextColumn get frequency =>
      text().check(frequency.isIn(const ['daily', 'weekly', 'monthly', 'yearly']))();

  /// Every N periods.
  IntColumn get interval => integer()();

  /// 1-31, or -1 for the last day of the month.
  IntColumn get byMonthDay => integer().nullable()();

  /// Local date `YYYY-MM-DD` of the first occurrence.
  TextColumn get startOn => text()();

  /// Local date `YYYY-MM-DD`, inclusive.
  TextColumn get endOn => text().nullable()();
  IntColumn get maxOccurrences => integer().nullable()();

  /// Posted plus skipped occurrences.
  IntColumn get occurrenceCount => integer().withDefault(const Constant(0))();

  /// Local date `YYYY-MM-DD`; null when the rule has finished.
  TextColumn get nextDueOn => text().nullable()();
  TextColumn get mode => text().check(mode.isIn(const ['autoPost', 'ask']))();
  TextColumn get status => text()
      .withDefault(const Constant('active'))
      .check(status.isIn(const ['active', 'paused', 'ended']))();

  /// Time of the due-date notice, in minutes since local midnight; null means
  /// the default time. It never changes when the movement is posted.
  IntColumn get noticeMinute => integer().nullable().check(noticeMinute.isBetweenValues(0, 1439))();

  @override
  List<String> get customConstraints => [
    'CHECK (amount_minor > 0)',
    'CHECK ("interval" >= 1)',
    "CHECK ((kind = 'transfer' AND to_account_id IS NOT NULL "
        'AND to_account_id <> account_id) OR '
        "(kind <> 'transfer' AND to_account_id IS NULL))",
    "CHECK (to_amount_minor IS NULL OR (kind = 'transfer' AND to_amount_minor > 0))",
    "CHECK (income_source_id IS NULL OR kind = 'income')",
    'CHECK (by_month_day IS NULL OR by_month_day = -1 OR by_month_day BETWEEN 1 AND 31)',
    'CHECK (max_occurrences IS NULL OR max_occurrences >= 1)',
    'CHECK (occurrence_count >= 0)',
  ];
}

@DataClassName('LoanRow')
@TableIndex(name: 'idx_loans_status', columns: {#status})
class Loans extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get direction => text().check(direction.isIn(const ['payable', 'receivable']))();
  TextColumn get counterpartyId => text().nullable().references(Counterparties, #id)();

  /// Hidden `loanPayable` / `loanReceivable` account; its currency is the loan's.
  @ReferenceName('loanAccountLoans')
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Account the installments are paid from (or received in); may use another currency.
  @ReferenceName('paymentAccountLoans')
  TextColumn get paymentAccountId => text().nullable().references(Accounts, #id)();
  IntColumn get principalMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();

  /// Nominal annual rate in basis points (1 % = 100 bp).
  IntColumn get interestRateBp => integer()();
  TextColumn get interestMethod =>
      text().check(interestMethod.isIn(const ['none', 'flat', 'french', 'interestOnly']))();

  /// How the rate was typed: `annual` or `perPeriod` (the stored bp is always annual).
  TextColumn get rateEntry => text()
      .withDefault(const Constant('annual'))
      .check(rateEntry.isIn(const ['annual', 'perPeriod']))();

  /// One-off closing cost, in the loan currency.
  IntColumn get closingCostMinor =>
      integer().withDefault(const Constant(0)).check(closingCostMinor.isBiggerOrEqualValue(0))();
  TextColumn get lateFeeKind => text()
      .withDefault(const Constant('none'))
      .check(lateFeeKind.isIn(const ['none', 'percent', 'fixed']))();
  IntColumn get lateFeeBp =>
      integer().withDefault(const Constant(0)).check(lateFeeBp.isBetweenValues(0, 10000))();
  IntColumn get lateFeeMinor =>
      integer().withDefault(const Constant(0)).check(lateFeeMinor.isBiggerOrEqualValue(0))();
  IntColumn get lateGraceDays =>
      integer().withDefault(const Constant(0)).check(lateGraceDays.isBetweenValues(0, 60))();
  IntColumn get prepayPenaltyBp =>
      integer().withDefault(const Constant(0)).check(prepayPenaltyBp.isBetweenValues(0, 10000))();

  /// Months after the start during which the penalty applies; null = always.
  IntColumn get prepayPenaltyMonths =>
      integer().nullable().check(prepayPenaltyMonths.isBetweenValues(1, 600))();
  TextColumn get collateralKind => text()
      .withDefault(const Constant('none'))
      .check(collateralKind.isIn(const ['none', 'property', 'vehicle', 'savings', 'other']))();
  TextColumn get collateralNote => text().withLength(max: 200).nullable()();

  /// Local date `YYYY-MM-DD`.
  TextColumn get startOn => text()();

  /// Null = open-ended loan (only with `interest_method` `none` or `interestOnly`).
  IntColumn get termCount => integer().nullable()();
  TextColumn get frequency =>
      text().check(frequency.isIn(const ['weekly', 'biweekly', 'monthly', 'custom']))();

  /// Days between installments; only for `custom`.
  IntColumn get intervalDays => integer().nullable()();

  /// Local date `YYYY-MM-DD` of the first installment; null = start + one period.
  TextColumn get firstDueOn => text().nullable()();
  TextColumn get status => text()
      .withDefault(const Constant('active'))
      .check(status.isIn(const ['active', 'paid', 'writtenOff']))();
  TextColumn get notes => text().withLength(max: 1000).nullable()();

  /// Credit card this loan is a plan of (extra financing or installment purchase).
  @ReferenceName('cardPlanLoans')
  TextColumn get cardAccountId => text().nullable().references(Accounts, #id)();
  TextColumn get cardPlanKind =>
      text().nullable().check(cardPlanKind.isIn(const ['extraFinancing', 'installmentPurchase']))();

  /// Account that received the money of an `extraFinancing` plan.
  @ReferenceName('disbursementLoans')
  TextColumn get disbursementAccountId => text().nullable().references(Accounts, #id)();

  @override
  List<String> get customConstraints => [
    'CHECK ((card_account_id IS NULL) = (card_plan_kind IS NULL))',
    "CHECK (card_plan_kind IS NULL OR direction = 'payable')",
    'CHECK (principal_minor > 0)',
    'CHECK (interest_rate_bp BETWEEN 0 AND 1000000)',
    'CHECK (term_count IS NULL OR term_count BETWEEN 1 AND 600)',
    // `none` may be open-ended or have a term (interest-free installments);
    // `flat`/`french` need a term; `interestOnly` has none.
    "CHECK (term_count IS NOT NULL OR interest_method IN ('none', 'interestOnly'))",
    "CHECK (term_count IS NULL OR interest_method <> 'interestOnly')",
    "CHECK (interest_method <> 'interestOnly' OR interest_rate_bp > 0)",
    "CHECK (late_fee_kind <> 'percent' OR late_fee_bp > 0)",
    "CHECK (late_fee_kind <> 'fixed' OR late_fee_minor > 0)",
    "CHECK ((frequency = 'custom') = (interval_days IS NOT NULL))",
    'CHECK (interval_days IS NULL OR interval_days BETWEEN 1 AND 366)',
  ];
}

@DataClassName('LoanInstallmentRow')
@TableIndex(name: 'idx_installment_seq', columns: {#loanId, #seq}, unique: true)
@TableIndex(name: 'idx_installment_due', columns: {#status, #dueOn})
class LoanInstallments extends Table with SyncColumns {
  TextColumn get loanId => text().references(Loans, #id)();
  IntColumn get seq => integer().check(seq.isBiggerOrEqualValue(1))();

  /// Local date `YYYY-MM-DD`.
  TextColumn get dueOn => text()();
  IntColumn get principalMinor => integer().check(principalMinor.isBiggerOrEqualValue(0))();
  IntColumn get interestMinor => integer().check(interestMinor.isBiggerOrEqualValue(0))();
  IntColumn get feeMinor =>
      integer().withDefault(const Constant(0)).check(feeMinor.isBiggerOrEqualValue(0))();
  IntColumn get insuranceMinor =>
      integer().withDefault(const Constant(0)).check(insuranceMinor.isBiggerOrEqualValue(0))();

  /// Amount already paid toward this installment, in the loan currency.
  IntColumn get paidMinor =>
      integer().withDefault(const Constant(0)).check(paidMinor.isBiggerOrEqualValue(0))();
  TextColumn get status => text()
      .withDefault(const Constant('due'))
      .check(status.isIn(const ['due', 'partial', 'paid', 'skipped']))();

  /// Set when the user skipped the automatic posting of this installment.
  BoolColumn get autoPostSkipped => boolean().withDefault(const Constant(false))();
}

@DataClassName('LoanPaymentRow')
@TableIndex(name: 'idx_loan_payments_loan', columns: {#loanId})
class LoanPayments extends Table with SyncColumns {
  TextColumn get loanId => text().references(Loans, #id)();
  TextColumn get installmentId => text().nullable().references(LoanInstallments, #id)();

  /// Local date `YYYY-MM-DD`.
  TextColumn get paidOn => text()();
  @ReferenceName('principalPayments')
  TextColumn get principalTxId => text().nullable().references(Transactions, #id)();
  @ReferenceName('interestPayments')
  TextColumn get interestTxId => text().nullable().references(Transactions, #id)();
  @ReferenceName('feePayments')
  TextColumn get feeTxId => text().nullable().references(Transactions, #id)();
  @ReferenceName('insurancePayments')
  TextColumn get insuranceTxId => text().nullable().references(Transactions, #id)();
  TextColumn get kind => text().check(
    kind.isIn(const ['installment', 'extra', 'disbursement', 'writeOff', 'closingCost']),
  )();

  /// Amounts applied by this payment, in the loan currency (the transactions
  /// may be in the payment account's currency). Used to revert it exactly.
  IntColumn get principalMinor =>
      integer().withDefault(const Constant(0)).check(principalMinor.isBiggerOrEqualValue(0))();
  IntColumn get interestMinor =>
      integer().withDefault(const Constant(0)).check(interestMinor.isBiggerOrEqualValue(0))();
  IntColumn get feeMinor =>
      integer().withDefault(const Constant(0)).check(feeMinor.isBiggerOrEqualValue(0))();
  IntColumn get insuranceMinor =>
      integer().withDefault(const Constant(0)).check(insuranceMinor.isBiggerOrEqualValue(0))();
}

/// Annual rate changes of a loan (live-row unique index in `indexes.drift`).
@DataClassName('LoanRateChangeRow')
class LoanRateChanges extends Table with SyncColumns {
  TextColumn get loanId => text().references(Loans, #id)();

  /// Local date `YYYY-MM-DD`.
  TextColumn get effectiveOn => text()();
  IntColumn get rateBp => integer().check(rateBp.isBetweenValues(0, 1000000))();
}

/// Insurance charged with each installment of a loan.
@DataClassName('LoanInsuranceRow')
@TableIndex(name: 'idx_loan_insurances_loan', columns: {#loanId})
class LoanInsurances extends Table with SyncColumns {
  TextColumn get loanId => text().references(Loans, #id)();
  TextColumn get kind => text().check(kind.isIn(const ['life', 'fire', 'vehicle', 'other']))();
  TextColumn get label => text().withLength(max: 60).nullable()();
  IntColumn get amountMinor => integer().check(amountMinor.isBiggerThanValue(0))();

  /// Local dates `YYYY-MM-DD`.
  TextColumn get effectiveOn => text()();
  TextColumn get endsOn => text().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (ends_on IS NULL OR ends_on > effective_on)'];
}

/// Savings pledged as collateral (live-row unique index in `indexes.drift`).
@DataClassName('LoanGuaranteeRow')
@TableIndex(name: 'idx_loan_guarantees_account', columns: {#accountId})
class LoanGuarantees extends Table with SyncColumns {
  TextColumn get loanId => text().references(Loans, #id)();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get amountMinor => integer().check(amountMinor.isBiggerThanValue(0))();
}

/// Courier (casillero) used to ship online purchases.
@DataClassName('CourierRow')
class Couriers extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get perLbMinor => integer().check(perLbMinor.isBiggerOrEqualValue(0))();
  IntColumn get fixedFeeMinor => integer().check(fixedFeeMinor.isBiggerOrEqualValue(0))();
}

/// Online purchase with its estimated landed cost (product, courier, taxes).
@DataClassName('OnlinePurchaseRow')
class OnlinePurchases extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get status => text()
      .withDefault(const Constant('ordered'))
      .check(status.isIn(const ['ordered', 'received', 'cancelled']))();

  /// Local date `YYYY-MM-DD`.
  TextColumn get orderedOn => text()();
  TextColumn get courierId => text().nullable().references(Couriers, #id)();
  TextColumn get baseCurrency => text().withLength(min: 3, max: 3)();
  IntColumn get priceUsdMinor => integer().check(priceUsdMinor.isBiggerOrEqualValue(0))();
  IntColumn get shippingUsdMinor => integer().check(shippingUsdMinor.isBiggerOrEqualValue(0))();
  IntColumn get weightTenthsLb => integer().check(weightTenthsLb.isBiggerOrEqualValue(0))();
  IntColumn get dutyBp => integer().check(dutyBp.isBetweenValues(0, 10000))();
  IntColumn get itbisBp => integer().check(itbisBp.isBetweenValues(0, 10000))();
  IntColumn get thresholdUsdMinor => integer().check(thresholdUsdMinor.isBiggerOrEqualValue(0))();

  /// Rate USD -> base currency, x 10^8.
  IntColumn get fxRateE8 => integer().check(fxRateE8.isBiggerThanValue(0))();
  IntColumn get estProductMinor => integer().check(estProductMinor.isBiggerOrEqualValue(0))();
  IntColumn get estCourierMinor => integer().check(estCourierMinor.isBiggerOrEqualValue(0))();
  IntColumn get estTaxesMinor => integer().check(estTaxesMinor.isBiggerOrEqualValue(0))();
  IntColumn get estTotalMinor => integer().check(estTotalMinor.isBiggerOrEqualValue(0))();

  /// Installment plan used to pay the product, if any.
  TextColumn get productLoanId => text().nullable().references(Loans, #id)();
  TextColumn get note => text().withLength(max: 500).nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (est_total_minor = est_product_minor + est_courier_minor + est_taxes_minor)',
  ];
}

/// Minimum payment noted by the user for a credit card statement
/// (live-row unique index in `indexes.drift`).
@DataClassName('CardStatementNoteRow')
class CardStatementNotes extends Table with SyncColumns {
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Local date `YYYY-MM-DD` of the statement cut.
  TextColumn get statementOn => text()();
  IntColumn get minPaymentMinor => integer().check(minPaymentMinor.isBiggerOrEqualValue(0))();
}

/// Yield settings of a `savings` account (0 or 1 live row per account).
///
/// The live-row unique index lives in `indexes.drift` (partial indexes are
/// not expressible with `@TableIndex`).
@DataClassName('SavingsProfileRow')
class SavingsProfiles extends Table with SyncColumns {
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get institution =>
      text().check(institution.isIn(const ['bank', 'association', 'cooperative', 'other']))();
  TextColumn get kind => text().check(
    kind.isIn(const ['demand', 'contributions', 'programmed', 'christmas', 'certificate']),
  )();

  /// `none` = simple interest.
  TextColumn get compounding => text().check(
    compounding.isIn(const ['none', 'monthly', 'quarterly', 'annual', 'atMaturity']),
  )();
  IntColumn get dayCount =>
      integer().withDefault(const Constant(360)).check(dayCount.isIn(const [360, 365]))();

  /// ISR withholding in basis points (10 % = 1000).
  IntColumn get withholdingBp =>
      integer().withDefault(const Constant(1000)).check(withholdingBp.isBetweenValues(0, 10000))();

  /// Local date `YYYY-MM-DD`; for certificates equals the maturity.
  TextColumn get lockedUntil => text().nullable()();

  /// Certificate-only columns: all set when `kind = certificate`, all null otherwise.
  TextColumn get startOn => text().nullable()();
  IntColumn get termMonths => integer().nullable()();
  TextColumn get maturityOn => text().nullable()();
  BoolColumn get autoRenew => boolean().nullable()();
  TextColumn get payout => text().nullable().check(payout.isIn(const ['reinvest', 'account']))();
  @ReferenceName('payoutProfiles')
  TextColumn get payoutAccountId => text().nullable().references(Accounts, #id)();

  /// Share of the earned interest lost on early cancellation, in basis points.
  IntColumn get earlyPenaltyBp => integer().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK ((kind = \'certificate\') = (start_on IS NOT NULL AND term_months IS NOT NULL '
        'AND maturity_on IS NOT NULL AND auto_renew IS NOT NULL AND payout IS NOT NULL '
        'AND early_penalty_bp IS NOT NULL))',
    'CHECK (term_months IS NULL OR term_months BETWEEN 1 AND 600)',
    'CHECK (early_penalty_bp IS NULL OR early_penalty_bp BETWEEN 0 AND 10000)',
    "CHECK (payout IS NULL OR payout <> 'account' OR payout_account_id IS NOT NULL)",
    "CHECK (compounding <> 'atMaturity' OR kind = 'certificate')",
    "CHECK (kind <> 'christmas' OR compounding = 'none')",
  ];
}

/// Nominal annual rate history of a savings account (see `indexes.drift`).
@DataClassName('SavingsRateRow')
class SavingsRates extends Table with SyncColumns {
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get rateBp => integer().check(rateBp.isBetweenValues(0, 100000))();

  /// Local date `YYYY-MM-DD`.
  TextColumn get effectiveOn => text()();
}

@DataClassName('SavingsGoalRow')
@TableIndex(name: 'idx_goals_account', columns: {#accountId})
class SavingsGoals extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  IntColumn get targetMinor => integer().check(targetMinor.isBiggerThanValue(0))();

  /// The currency of the goal's account.
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Local date `YYYY-MM-DD`; base of the expected pace.
  TextColumn get startOn => text()();

  /// Local date `YYYY-MM-DD`; always after `startOn`.
  TextColumn get deadline => text().nullable()();
  TextColumn get status => text()
      .withDefault(const Constant('active'))
      .check(status.isIn(const ['active', 'achieved', 'archived']))();
  TextColumn get achievedOn => text().nullable()();
  TextColumn get colorToken => text().withDefault(const Constant('slate'))();
  TextColumn get icon => text().nullable()();
  TextColumn get notes => text().withLength(max: 1000).nullable()();

  @override
  List<String> get customConstraints => ['CHECK (deadline IS NULL OR deadline > start_on)'];
}

/// Progress of a goal = sum of its live contributions (see `indexes.drift`).
@DataClassName('GoalContributionRow')
@TableIndex(name: 'idx_goal_contributions_goal', columns: {#goalId})
class GoalContributions extends Table with SyncColumns {
  TextColumn get goalId => text().references(SavingsGoals, #id)();
  TextColumn get kind =>
      text().check(kind.isIn(const ['deposit', 'withdrawal', 'assign', 'release']))();

  /// Set if and only if `kind` is `deposit` or `withdrawal`.
  TextColumn get transactionId => text().nullable().references(Transactions, #id)();

  /// Signed, in the goal's currency: positive for deposit/assign, negative otherwise.
  IntColumn get amountMinor => integer()();

  /// Local date `YYYY-MM-DD`.
  TextColumn get occurredOn => text()();

  @override
  List<String> get customConstraints => [
    "CHECK ((kind IN ('deposit', 'withdrawal')) = (transaction_id IS NOT NULL))",
    "CHECK ((kind IN ('deposit', 'assign') AND amount_minor > 0) OR "
        "(kind IN ('withdrawal', 'release') AND amount_minor < 0))",
  ];
}

/// Local-only (never synced): one row per recurring occurrence that was not
/// posted automatically and needs the user's attention.
@DataClassName('RecurringPendingNoticeRow')
class RecurringPendingNotices extends Table {
  TextColumn get ruleId => text()();

  /// Local date `YYYY-MM-DD` of the occurrence.
  TextColumn get dueOn => text()();
  TextColumn get enteredOn => text()();
  TextColumn get reason => text()();
  IntColumn get noticesSent =>
      integer().withDefault(const Constant(0)).check(noticesSent.isBetweenValues(0, 4))();
  IntColumn get resolvedAt => integer().nullable()();
  TextColumn get resolution => text().nullable().check(
    resolution.isNull() | resolution.isIn(const ['posted', 'skipped', 'expired']),
  )();

  @override
  Set<Column<Object>> get primaryKey => {ruleId, dueOn};
}

/// Local-only key/value metadata (seed version, migration flags).
@DataClassName('AppMetaRow')
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Local-only sync cursor per synced table: keyset position of the last row
/// received, `(server_updated_at in UTC microseconds, id)`. `cursor_id` is ''
/// at the start. Never uploaded.
@DataClassName('SyncCursorRow')
class SyncCursors extends Table {
  // `tableName` is taken by Drift's Table; the SQL column is still table_name.
  TextColumn get syncedTable => text().named('table_name')();
  IntColumn get cursorUs => integer()();
  TextColumn get cursorId => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {syncedTable};
}

/// Local-only (never synced) review inbox: drafts read from pasted alerts
/// (later e-mail and AI) waiting for the user to approve or discard them.
/// The pasted text itself is never stored.
@DataClassName('PendingItemRow')
@TableIndex(name: 'idx_pending_status_created', columns: {#status, #createdAt})
class PendingItems extends Table {
  TextColumn get id => text()();
  TextColumn get source =>
      text().check(source.isIn(const ['email', 'paste', 'csv', 'ai', 'notification']))();
  TextColumn get payloadJson => text().check(payloadJson.length.isSmallerOrEqualValue(4096))();
  IntColumn get confidenceBp => integer().check(confidenceBp.isBetweenValues(0, 10000))();
  TextColumn get dedupeHash => text()();
  TextColumn get sourceRefHash => text().nullable()();
  TextColumn get status => text()
      .withDefault(const Constant('pending'))
      .check(status.isIn(const ['pending', 'approved', 'rejected']))();
  TextColumn get transactionId => text().nullable().references(Transactions, #id)();
  IntColumn get createdAt => integer()();
  IntColumn get decidedAt => integer().nullable()();

  /// Text of a notification that could not be read (shown for manual review).
  TextColumn get rawText => text().nullable().check(rawText.length.isSmallerOrEqualValue(2000))();

  /// Short label of the app that produced the item (e.g. the bank app name).
  TextColumn get sourceLabel =>
      text().nullable().check(sourceLabel.length.isSmallerOrEqualValue(60))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Local-only: hashes of e-mails already read, so none is processed twice.
/// Never stores the body.
@DataClassName('ProcessedMessageRow')
class ProcessedMessages extends Table {
  TextColumn get messageIdHash => text()();
  IntColumn get processedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {messageIdHash};
}
