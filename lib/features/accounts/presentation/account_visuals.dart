import 'package:material_ui/material_ui.dart';

import '../domain/account.dart';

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
