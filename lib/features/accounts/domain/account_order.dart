import 'account.dart';

/// Which account a form starts on.
extension AccountOrder on List<Account> {
  /// The accounts of [recentIds] (latest first), then the others as they were.
  List<Account> byRecentUse(List<String> recentIds) => [
    for (final id in recentIds)
      for (final a in this)
        if (a.id == id) a,
    for (final a in this)
      if (!recentIds.contains(a.id)) a,
  ];

  /// The first account that holds money of the person: a credit card only
  /// when there is nothing else.
  Account? get firstWithMoney => where((a) => !a.isCreditCard).firstOrNull ?? firstOrNull;
}
