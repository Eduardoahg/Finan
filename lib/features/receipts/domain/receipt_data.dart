/// What a receipt says, as far as it could be read. Null means not found or
/// not certain.
class ReceiptData {
  const ReceiptData({this.amountMinor, this.otherCurrencyCode, this.occurredOn, this.merchant});

  /// Total to pay, in minor units of the account currency.
  final int? amountMinor;

  /// Currency of the total when it is not the one of the account; then
  /// [amountMinor] is null.
  final String? otherCurrencyCode;

  /// Local date, `YYYY-MM-DD`.
  final String? occurredOn;

  final String? merchant;

  bool get isEmpty => amountMinor == null && occurredOn == null && merchant == null;
}
