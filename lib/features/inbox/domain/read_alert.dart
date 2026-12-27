import 'package:freezed_annotation/freezed_annotation.dart';

part 'read_alert.freezed.dart';

/// What a bank alert says happened.
enum AlertKind { expense, income, withdrawal, declined }

/// The fields read from one bank alert. Untrusted input: every value was
/// validated by the reader (amount in range, real date, four-digit card).
@freezed
abstract class ReadAlert with _$ReadAlert {
  const factory ReadAlert({
    required AlertKind kind,
    required int amountMinor,
    required String currencyCode,

    /// Local date `YYYY-MM-DD`, or null when the alert has no date.
    String? occurredOn,
    String? last4,

    /// The text names two or more different endings, so [last4] is null.
    @Default(false) bool mixedLast4,
    String? merchant,
    String? channel,
    String? bankName,

    /// 0–10 000: how sure the reader is.
    required int confidenceBp,
  }) = _ReadAlert;
}
