import 'package:finan_app/core/money/money.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/goals/domain/goal_validator.dart';
import 'package:finan_app/features/transactions/domain/transaction_validator.dart';
import 'package:flutter_test/flutter_test.dart';

const _accounts = <String, AccountFacts>{
  'dop': (currencyCode: 'DOP', isArchived: false),
  'usd': (currencyCode: 'USD', isArchived: false),
  'old': (currencyCode: 'DOP', isArchived: true),
  'loan': (currencyCode: 'DOP', isArchived: false),
};

GoalDraft _draft({
  String name = 'Viaje',
  int target = 100000,
  String currency = 'DOP',
  String account = 'dop',
  String startOn = '2027-01-01',
  String? deadline = '2027-12-31',
}) => GoalDraft(
  name: name,
  targetMinor: target,
  currencyCode: currency,
  accountId: account,
  startOn: startOn,
  deadline: deadline,
);

Map<String, String> _validate(GoalDraft d) =>
    GoalValidator.validate(d, accounts: _accounts, loanAccountIds: const {'loan'});

void main() {
  test('valid draft has no errors', () {
    expect(_validate(_draft()), isEmpty);
    expect(_validate(_draft(deadline: null)), isEmpty);
  });

  test('name must be 1..80 after trim', () {
    expect(_validate(_draft(name: '  ')), contains('name'));
    expect(_validate(_draft(name: 'x' * 81)), contains('name'));
    expect(_validate(_draft(name: 'x' * 80)), isEmpty);
  });

  test('target must be > 0 and <= kMaxAbsMinor', () {
    expect(_validate(_draft(target: 0)), contains('target'));
    expect(_validate(_draft(target: -5)), contains('target'));
    expect(_validate(_draft(target: kMaxAbsMinor + 1)), contains('target'));
    expect(_validate(_draft(target: kMaxAbsMinor)), isEmpty);
  });

  test('account must exist, be active and not be a loan account', () {
    expect(_validate(_draft(account: 'nope')), contains('account'));
    expect(_validate(_draft(account: 'old')), contains('account'));
    expect(_validate(_draft(account: 'loan')), contains('account'));
  });

  test('deadline must be after startOn', () {
    expect(_validate(_draft(deadline: '2027-01-01')), contains('deadline'));
    expect(_validate(_draft(deadline: '2026-12-31')), contains('deadline'));
    expect(_validate(_draft(deadline: '2027-01-02')), isEmpty);
  });

  test('currency must match the account', () {
    expect(_validate(_draft(currency: 'USD')), contains('currency'));
    expect(_validate(_draft(account: 'usd', currency: 'USD')), isEmpty);
  });
}
