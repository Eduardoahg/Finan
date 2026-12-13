import '../../../l10n/l10n.dart';
import '../domain/online_purchase.dart';

String purchaseStatusLabel(AppLocalizations l10n, PurchaseStatus status) => switch (status) {
  PurchaseStatus.ordered => l10n.purchaseStatusOrdered,
  PurchaseStatus.received => l10n.purchaseStatusReceived,
  PurchaseStatus.cancelled => l10n.purchaseStatusCancelled,
};
