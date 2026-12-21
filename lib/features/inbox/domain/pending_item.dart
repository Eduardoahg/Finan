import 'package:freezed_annotation/freezed_annotation.dart';

import 'pending_draft.dart';

part 'pending_item.freezed.dart';

enum PendingSource { email, paste, csv, ai, notification }

enum PendingStatus { pending, approved, rejected }

/// Why an item cannot be approved as is (shown as its state chip).
enum PendingIssue {
  missingAccount,
  missingDestination,
  needsRate,
  currencyMismatch,
  possibleDuplicate,
  declined,
  damaged,

  /// A notification whose text could not be parsed; only discardable.
  unreadable,
}

/// One item of the review inbox.
@freezed
abstract class PendingItem with _$PendingItem {
  const factory PendingItem({
    required String id,
    required PendingSource source,

    /// Null when the stored payload failed validation.
    PendingDraft? draft,
    required PendingStatus status,
    required DateTime createdAt,
    required List<PendingIssue> issues,

    /// Original text when it could not be read (notifications only).
    String? rawText,

    /// Short label of the app that produced the item.
    String? sourceLabel,
  }) = _PendingItem;

  const PendingItem._();

  bool get isReady => issues.isEmpty;
}
