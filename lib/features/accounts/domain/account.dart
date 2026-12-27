import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/money/currency.dart';

part 'account.freezed.dart';

enum AccountType {
  cash('Efectivo'),
  checking('Cuenta bancaria'),
  savings('Cuenta de ahorro'),
  creditCard('Tarjeta de crédito'),
  investment('Inversión'),
  piggyBank('Alcancía'),
  loanPayable('Préstamo por pagar'),
  loanReceivable('Préstamo por cobrar');

  const AccountType(this.label);
  final String label;

  /// Types the user can create directly (loan accounts come from Phase 3).
  static const userCreatable = [cash, checking, savings, creditCard, investment, piggyBank];

  /// Plural group titles for account lists.
  String get groupLabel => switch (this) {
    cash => 'Efectivo',
    checking => 'Cuentas bancarias',
    savings => 'Ahorros',
    creditCard => 'Tarjetas de crédito',
    investment => 'Inversiones',
    piggyBank => 'Alcancías',
    loanPayable => 'Préstamos por pagar',
    loanReceivable => 'Préstamos por cobrar',
  };

  /// The hidden account behind a loan: listed in Loans, never in Accounts.
  bool get isLoan => this == loanPayable || this == loanReceivable;

  bool get isLiability => this == creditCard || this == loanPayable;
}

@freezed
abstract class Account with _$Account {
  const factory Account({
    required String id,
    required String name,
    required AccountType type,
    required String currencyCode,
    required int openingBalanceMinor,
    required DateTime openingDate,
    int? creditLimitMinor,
    int? statementDay,
    int? paymentDueDay,
    String? institution,
    String? last4,
    @Default('forest') String colorToken,
    String? icon,
    @Default(true) bool includeInNetWorth,
    @Default(false) bool isArchived,
    @Default(0) int sortOrder,
  }) = _Account;

  const Account._();

  Currency get currency => Currency.of(currencyCode);
  bool get isCreditCard => type == AccountType.creditCard;

  /// `sortOrder` of the main wallet; every other account has 0. The field
  /// already syncs, so every device agrees. It is above 0 because versions up
  /// to 0.9.3 sort by it and start their forms on the first account.
  static const mainWalletSortOrder = 1;

  /// The cash account that receives withdrawals when there are several.
  bool get isMainWallet => type == AccountType.cash && sortOrder == mainWalletSortOrder;
}

/// An account plus its balance derived from transactions.
@freezed
abstract class AccountWithBalance with _$AccountWithBalance {
  const factory AccountWithBalance({required Account account, required int balanceMinor}) =
      _AccountWithBalance;

  const AccountWithBalance._();

  /// For credit cards: limit + balance (balance is negative when in debt).
  int? get availableCreditMinor {
    final limit = account.creditLimitMinor;
    if (!account.isCreditCard || limit == null) return null;
    return limit + balanceMinor;
  }
}
