import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_icons.dart';
import '../domain/account.dart';

/// The icon chosen for [account], or the one of its type.
IconData accountIcon(Account account) =>
    AppIcons.of(account.icon, fallback: accountTypeIcon(account.type));

IconData accountTypeIcon(AccountType type) => switch (type) {
  AccountType.cash => Icons.payments_outlined,
  AccountType.checking => Icons.account_balance_outlined,
  AccountType.savings => Icons.savings_outlined,
  AccountType.creditCard => Icons.credit_card_outlined,
  AccountType.investment => Icons.show_chart,
  AccountType.piggyBank => Icons.savings_outlined,
  AccountType.loanPayable => Icons.request_quote_outlined,
  AccountType.loanReceivable => Icons.handshake_outlined,
};
