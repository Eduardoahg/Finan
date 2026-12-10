import '../../../core/result/result.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'pending_occurrence.dart';
import 'recurring_rule.dart';

/// Outcome of one generator run.
typedef GeneratorReport = ({int posted, int blocked, int expired});

abstract interface class RecurringRepository {
  Stream<List<RecurringRule>> watchRules();

  Future<RecurringRule?> getById(String id);

  /// Creates the rule, or edits it when `draft.id` is set. Editing keeps
  /// `occurrenceCount` and recomputes `nextDueOn` after the last resolved
  /// occurrence; an `ended` rule with future occurrences becomes `active`.
  Future<Result<RecurringRule>> save(RecurringRuleDraft draft);

  /// "Hacer recurrente": links [transactionId] as occurrence 1 of a new rule.
  Future<Result<RecurringRule>> createFromTransaction(
    String transactionId,
    RecurringRuleDraft draft,
  );

  Future<Result<void>> pause(String id);

  /// Occurrences due while paused go to "Por confirmar" with reason `paused`.
  Future<Result<void>> resume(String id);

  /// Soft delete. Posted transactions are untouched.
  Future<Result<void>> delete(String id);

  /// Posts the occurrence [dueOn] (optionally with [edited] data) and
  /// advances the rule. Returns the transaction id, or an empty string when
  /// the occurrence was already processed.
  Future<Result<String>> post(String ruleId, String dueOn, {TransactionDraft? edited});

  /// Skips the occurrence [dueOn] and advances the rule.
  Future<Result<void>> skip(String ruleId, String dueOn);

  /// Posts due `autoPost` occurrences, parks blocked and `ask` ones in the
  /// inbox and expires stale inbox items. Safe to run repeatedly or
  /// concurrently.
  Future<GeneratorReport> runGenerator();

  /// Rebuilds and reschedules the OS notices (e.g. after privacy mode
  /// changes). Never throws.
  Future<void> syncNotices();

  Stream<List<PendingOccurrence>> watchPending();

  /// History of occurrences that expired and were skipped automatically.
  Stream<List<PendingOccurrence>> watchAutoSkipped();
}
