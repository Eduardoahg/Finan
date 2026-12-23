import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/purchases/data/drift_online_purchase_repository.dart';
import 'package:finan_app/features/purchases/domain/customs_estimate.dart';
import 'package:finan_app/features/purchases/domain/online_purchase_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync_test_helpers.dart';
import 'two_devices.dart';

const _input = CustomsInput(
  priceUsdMinor: 10000,
  shippingUsdMinor: 0,
  weightTenthsLb: 10,
  courierPerLbMinor: 350,
  courierFixedMinor: 0,
  courierCurrency: 'USD',
  dutyBp: kDefaultDutyBp,
  itbisBp: kDefaultItbisBp,
  thresholdUsdMinor: kDefaultCustomsThresholdUsdMinor,
  baseCurrency: 'DOP',
  fxRateE8: 6000000000,
);

/// An expense that existed on its own never disappears because of the
/// purchase it is linked to.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final start = DateTime(2026, 12, 10, 9);
  late TwoDevices two;
  late String purchaseId;

  DriftOnlinePurchaseRepository purchases(Device d) =>
      DriftOnlinePurchaseRepository(d.db, d.clock, IdGenerator(), d.transactions);

  Future<Map<String, TransactionRow>> transactions(Device d) async => {
    for (final t in await d.db.select(d.db.transactions).get()) t.id: t,
  };

  setUp(() async {
    two = TwoDevices(start);
    await addSettings(two.a.db, 'settings');
    await addAccount(two.a.db, 'acc');
    await addTx(two.a.db, 'tx-1', accountId: 'acc');
    await addTx(two.a.db, 'tx-2', accountId: 'acc', amountMinor: 200);
    purchaseId = ok(
      await purchases(two.a).createFromEstimate(
        name: 'Audífonos',
        input: _input,
        estimate: estimateCustoms(_input),
        orderedOn: '2026-12-01',
      ),
    );
    await two.settle();
  });
  tearDown(() => two.close());

  for (final bFirst in [false, true]) {
    final order = bFirst ? 'B first' : 'A first';

    test('each device links a different expense, $order: both expenses stay', () async {
      two.at(start.add(const Duration(minutes: 1)));
      ok(
        await purchases(two.a)
            .receive(purchaseId, d: const ReceiveDraft(product: LinkExpense('tx-1'))),
      );
      two.at(start.add(const Duration(minutes: 2)));
      ok(
        await purchases(two.b)
            .receive(purchaseId, d: const ReceiveDraft(product: LinkExpense('tx-2'))),
      );

      await two.settle(bFirst: bFirst);

      for (final d in [two.a, two.b]) {
        final txs = await transactions(d);
        expect(txs.values.where((t) => t.deletedAt == null).map((t) => t.id), {'tx-1', 'tx-2'});
        final linked = txs.values.where((t) => t.onlinePurchaseId != null).toList();
        expect(linked.map((t) => t.id), [if (bFirst) 'tx-2' else 'tx-1']);
      }
    });
  }

  test('an expense written for the purchase on both devices is still counted once', () async {
    const draft = ReceiveDraft(
      product: NewExpense(accountId: 'acc', amountMinor: 500, occurredOn: '2026-12-10'),
    );
    two.at(start.add(const Duration(minutes: 1)));
    ok(await purchases(two.a).receive(purchaseId, d: draft));
    ok(await purchases(two.b).receive(purchaseId, d: draft));

    await two.settle();

    for (final d in [two.a, two.b]) {
      final live = await d.liveTransactions();
      expect(live.where((t) => t.amountMinor == 500), hasLength(1));
      expect(live, hasLength(3));
    }
  });

  test('a synced expense that lost its link elsewhere is not deleted by the new one', () async {
    Future<void> write(String id, String? purchase, int minutes) => two.a.db.customUpdate(
      'UPDATE transactions SET online_purchase_id = ?, purchase_role = ?, updated_at = ?, '
      'sync_state = 1 WHERE id = ?',
      variables: [
        Variable<String>(purchase),
        Variable<String>(purchase == null ? null : 'product'),
        Variable<int>(start.add(Duration(minutes: minutes)).millisecondsSinceEpoch),
        Variable<String>(id),
      ],
      updates: {two.a.db.transactions},
    );
    await write('tx-1', purchaseId, 1);
    await two.settle();
    // On A the link moves to tx-2, and tx-1 is edited once more: B receives
    // tx-2 first, while its own tx-1 still has the link.
    two.at(start.add(const Duration(minutes: 3)));
    await write('tx-1', null, 2);
    await two.a.sync();
    await write('tx-2', purchaseId, 3);
    await two.a.sync();
    await write('tx-1', null, 4);
    await two.a.sync();

    two.at(start.add(const Duration(minutes: 10)));
    await two.settle(bFirst: true);

    for (final d in [two.a, two.b]) {
      final txs = await transactions(d);
      expect(txs['tx-1']!.deletedAt, isNull);
      expect(txs['tx-1']!.onlinePurchaseId, isNull);
      expect(txs['tx-2']!.onlinePurchaseId, purchaseId);
    }
  });
}
