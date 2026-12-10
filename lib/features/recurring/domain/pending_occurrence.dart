import 'package:freezed_annotation/freezed_annotation.dart';

part 'pending_occurrence.freezed.dart';

/// Why an occurrence sits in the "Por confirmar" inbox.
enum PendingReason {
  awaitingConfirmation,
  paused,
  missingRate,
  staleRate,
  missingToAmount,
  accountArchived,
  accountMissing,
  categoryMissing,
  currencyMismatch,
  invalid;

  /// Maps validator error keys to the closest reason. Any unmapped key, or
  /// an empty map, yields [invalid]. The validators do not distinguish an
  /// archived account from a missing one by key, so both map to
  /// [accountMissing]; callers that know better set [accountArchived]
  /// directly. `category` is not mapped: validators emit it for a transfer
  /// that carries a category, which is invalid data, while a deleted
  /// category is detected from state as [categoryMissing].
  static PendingReason fromValidation(Map<String, String> errors) {
    if (errors.isEmpty) return invalid;
    final reasons = <PendingReason>{};
    for (final key in errors.keys) {
      final r = _byKey[key];
      if (r == null) return invalid;
      reasons.add(r);
    }
    for (final r in _priority) {
      if (reasons.contains(r)) return r;
    }
    return invalid;
  }

  static const _byKey = {
    'fxRate': missingRate,
    'toAmount': missingToAmount,
    'account': accountMissing,
    'toAccount': accountMissing,
  };

  static const _priority = [missingRate, missingToAmount, accountMissing];
}

/// An occurrence waiting in the inbox. Dates are local `YYYY-MM-DD`.
@freezed
abstract class PendingOccurrence with _$PendingOccurrence {
  const factory PendingOccurrence({
    required String ruleId,
    required String dueOn,
    required String enteredOn,
    required PendingReason reason,
    required int noticesSent,
  }) = _PendingOccurrence;
}
