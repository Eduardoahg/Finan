import '../../../core/result/result.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'pending_item.dart';

/// What pasting an alert did.
sealed class PasteOutcome {
  const PasteOutcome();
}

final class Added extends PasteOutcome {
  const Added(this.id);
  final String id;
}

final class AlreadyPasted extends PasteOutcome {
  const AlreadyPasted();
}

final class NoAmount extends PasteOutcome {
  const NoAmount();
}

final class BatchOutcome {
  const BatchOutcome({required this.approved, required this.failed});
  final int approved;
  final int failed;
}

/// The review inbox. Nothing here writes to the ledger except [approve]
/// and [approveReady].
abstract interface class InboxRepository {
  /// Items waiting for review, newest first.
  Stream<List<PendingItem>> watchPending();
  Stream<int> watchPendingCount();
  Future<Result<PasteOutcome>> addFromPaste(String text);

  /// Creates the transaction and closes the item. Returns the transaction
  /// id. With [edited] the user's form values are used.
  Future<Result<String>> approve(String id, {TransactionDraft? edited});
  Future<Result<BatchOutcome>> approveReady();
  Future<Result<void>> reject(String id);
  Future<Result<void>> undoReject(String id);

  /// Deletes approved and discarded items decided more than 30 days ago.
  Future<Result<int>> purgeDecided();
}
