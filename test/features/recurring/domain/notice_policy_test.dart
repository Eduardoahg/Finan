import 'package:finan_app/features/recurring/domain/notice_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const entered = '2027-01-01';

  test('notice times at 09:00 on days 15/25/30/45', () {
    expect(NoticePolicy.noticeAt(entered, NoticeStage.first), DateTime(2027, 1, 16, 9));
    expect(NoticePolicy.noticeAt(entered, NoticeStage.second), DateTime(2027, 1, 26, 9));
    expect(NoticePolicy.noticeAt(entered, NoticeStage.third), DateTime(2027, 1, 31, 9));
    expect(NoticePolicy.noticeAt(entered, NoticeStage.lastChance), DateTime(2027, 2, 15, 9));
    expect(NoticeStage.values.map((s) => s.day), [15, 25, 30, 45]);
  });

  test('expires two calendar days after last chance', () {
    expect(NoticePolicy.expiresAt(entered), DateTime(2027, 2, 17, 9));
  });

  test('dueStages with one sent at 01-27 is [second]', () {
    expect(NoticePolicy.dueStages(entered, 1, DateTime(2027, 1, 27, 10)), [NoticeStage.second]);
  });

  test('dueStages after days without opening returns all pending in order', () {
    expect(
      NoticePolicy.dueStages(entered, 0, DateTime(2027, 2, 16)),
      NoticeStage.values,
    );
    expect(
      NoticePolicy.dueStages(entered, 2, DateTime(2027, 2, 16)),
      [NoticeStage.third, NoticeStage.lastChance],
    );
  });

  test('dueStages is empty before the first notice and once all sent', () {
    expect(NoticePolicy.dueStages(entered, 0, DateTime(2027, 1, 16, 8, 59)), isEmpty);
    expect(NoticePolicy.dueStages(entered, 4, DateTime(2027, 3, 1)), isEmpty);
  });

  test('isExpired flips at 09:00 on 02-17', () {
    expect(NoticePolicy.isExpired(entered, DateTime(2027, 2, 17, 8, 59)), isFalse);
    expect(NoticePolicy.isExpired(entered, DateTime(2027, 2, 17, 9)), isTrue);
  });

  test('clock moved back: no stages and not expired', () {
    final past = DateTime(2026, 12, 31, 23);
    expect(NoticePolicy.dueStages(entered, 0, past), isEmpty);
    expect(NoticePolicy.isExpired(entered, past), isFalse);
  });
}
