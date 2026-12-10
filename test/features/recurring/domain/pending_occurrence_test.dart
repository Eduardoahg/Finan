import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PendingReason.fromValidation', () {
    final cases = {
      'fxRate': PendingReason.missingRate,
      'toAmount': PendingReason.missingToAmount,
      'account': PendingReason.accountMissing,
      'toAccount': PendingReason.accountMissing,
    };
    cases.forEach((key, reason) {
      test('$key -> $reason', () {
        expect(PendingReason.fromValidation({key: 'x'}), reason);
      });
    });

    test('empty map -> invalid', () {
      expect(PendingReason.fromValidation({}), PendingReason.invalid);
    });

    test('category means "transfer with category", not a missing one -> invalid', () {
      expect(PendingReason.fromValidation({'category': 'x'}), PendingReason.invalid);
    });

    test('unmapped key -> invalid', () {
      expect(PendingReason.fromValidation({'amount': 'x'}), PendingReason.invalid);
    });

    test('mapped plus unmapped key -> invalid', () {
      expect(
        PendingReason.fromValidation({'fxRate': 'x', 'amount': 'y'}),
        PendingReason.invalid,
      );
    });

    test('several mapped keys -> highest priority', () {
      expect(
        PendingReason.fromValidation({'toAccount': 'x', 'fxRate': 'y'}),
        PendingReason.missingRate,
      );
    });
  });

  test('PendingOccurrence has value equality', () {
    const a = PendingOccurrence(
      ruleId: 'r',
      dueOn: '2027-01-01',
      enteredOn: '2027-01-02',
      reason: PendingReason.paused,
      noticesSent: 0,
    );
    expect(a, a.copyWith());
    expect(a == a.copyWith(noticesSent: 1), isFalse);
  });
}
