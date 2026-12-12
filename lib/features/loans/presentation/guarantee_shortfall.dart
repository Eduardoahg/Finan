import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../accounts/providers.dart';
import '../domain/guarantee_check.dart';
import '../providers.dart';

/// How far taking [withdrawMinor] out of [accountId] leaves the balance
/// below what loans pledge on it; null when nothing is pledged or it stays
/// covered. Reads the repositories directly: the auto-disposed providers
/// would be dropped while loading, as nothing listens to them here.
/// [returnedMinor] is money the edited entry already took out, so
/// editing it is not counted twice. The warning is advisory: a failed read
/// means no known guarantee and the withdrawal goes on.
Future<int?> guaranteeShortfall(
  WidgetRef ref, {
  required String accountId,
  required int withdrawMinor,
  int returnedMinor = 0,
}) async {
  try {
    final committed = (await ref
        .read(loanRepositoryProvider)
        .watchCommittedByAccount()
        .first)[accountId];
    if (committed == null) return null;
    final account = await ref.read(accountRepositoryProvider).watchAccount(accountId).first;
    if (account == null) return null;
    final shortfall = GuaranteeCheck.shortfall(
      balanceAfterMinor: account.balanceMinor + returnedMinor - withdrawMinor,
      committedMinor: committed,
    );
    return shortfall > 0 ? shortfall : null;
  } on Object catch (error, stack) {
    AppLogger.error('Guarantee read failed before a withdrawal', error, stack);

    return null;
  }
}
