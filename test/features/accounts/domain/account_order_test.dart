import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/domain/account_order.dart';
import 'package:flutter_test/flutter_test.dart';

Account _account(String id, [AccountType type = AccountType.checking]) => Account(
  id: id,
  name: id,
  type: type,
  currencyCode: 'DOP',
  openingBalanceMinor: 0,
  openingDate: DateTime(2026),
);

void main() {
  final wallet = _account('wallet', AccountType.cash);
  final bank = _account('bank');
  final card = _account('card', AccountType.creditCard);

  test('recently used accounts go first and the others keep their order', () {
    List<String> ids(List<String> recent) => [
      for (final a in [wallet, bank, card].byRecentUse(recent)) a.id,
    ];
    expect(ids(const []), ['wallet', 'bank', 'card']);
    expect(ids(const ['card', 'gone', 'bank']), ['card', 'bank', 'wallet']);
  });

  test('money to move does not start on a credit card unless there is nothing else', () {
    expect([card, bank].firstWithMoney?.id, 'bank');
    expect([card].firstWithMoney?.id, 'card');
    expect(<Account>[].firstWithMoney, isNull);
  });
}
