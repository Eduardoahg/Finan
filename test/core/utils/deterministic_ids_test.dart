import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('same input gives the same id, different input a different one', () {
    expect(DeterministicIds.installment('L1', 3), DeterministicIds.installment('L1', 3));
    expect(DeterministicIds.installment('L1', 3), isNot(DeterministicIds.installment('L1', 4)));
    expect(
      DeterministicIds.occurrence('R1', '2026-12-01'),
      isNot(DeterministicIds.installment('R1', 1)),
    );
    expect(Uuid.isValidUUID(fromString: DeterministicIds.userSettings('u1')), isTrue);
  });

  test('retired installment id is stable, valid and differs from the old id', () {
    final retired = DeterministicIds.retiredInstallment('old');
    expect(retired, DeterministicIds.retiredInstallment('old'));
    expect(retired, isNot(DeterministicIds.retiredInstallment('other')));
    expect(Uuid.isValidUUID(fromString: retired), isTrue);
  });

  test('automatic payments of one installment form a series of different ids', () {
    const part = InstallmentPart.principal;
    final ids = {
      for (var n = 0; n < 3; n++) ...[
        DeterministicIds.installmentPayment('I1', n),
        DeterministicIds.installmentPaymentTx('I1', part, n),
      ],
    };
    expect(ids, hasLength(6));
    expect(DeterministicIds.installmentPayment('I1', 0), DeterministicIds.installmentPayment('I1'));
  });

  test('ids are UUID v5', () {
    expect(DeterministicIds.installment('L1', 1)[14], '5');
    expect(DeterministicIds.occurrence('R1', '2026-12-01')[14], '5');
  });
}
