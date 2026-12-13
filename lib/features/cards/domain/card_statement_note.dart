import 'package:freezed_annotation/freezed_annotation.dart';

part 'card_statement_note.freezed.dart';

/// Minimum payment the user noted for one statement of a card.
@freezed
abstract class CardStatementNote with _$CardStatementNote {
  const factory CardStatementNote({
    required String accountId,

    /// Local date `YYYY-MM-DD` of the statement cut.
    required String statementOn,
    required int minPaymentMinor,
  }) = _CardStatementNote;
}
