import '../../../l10n/l10n.dart';
import '../domain/account_repository.dart';

/// Spanish texts shared by the account widgets.
extension AccountLabels on AppLocalizations {
  /// UI text for an [AccountDeleteRefusal] key, or null for any other key.
  String? accountDeleteRefusal(String key) => switch (key) {
    AccountDeleteRefusal.hasTransactions => accountDeleteHasTransactions,
    AccountDeleteRefusal.hasGoals => accountDeleteHasGoals,
    AccountDeleteRefusal.paysCertificateInterest => accountDeletePaysInterest,
    AccountDeleteRefusal.hasRecurring => accountDeleteHasRecurring,
    AccountDeleteRefusal.hasLoans => accountDeleteHasLoans,
    _ => null,
  };
}
