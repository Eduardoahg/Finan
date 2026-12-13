import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/purchases/data/drift_courier_repository.dart';
import 'package:finan_app/features/purchases/domain/courier.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

Map<String, String> fieldErrors<T>(Result<T> r) =>
    ((r as Err<T>).failure as ValidationFailure).fieldErrors;

void main() {
  late AppDatabase db;
  late DriftCourierRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftCourierRepository(db, FakeClock(DateTime(2026, 12, 12, 9)), IdGenerator());
  });
  tearDown(() => db.close());

  Courier draft({
    String name = 'Casillero Miami',
    String currency = 'USD',
    int perLb = 350,
    int fixedFee = 500,
  }) => Courier(
    id: '',
    name: name,
    currencyCode: currency,
    perLbMinor: perLb,
    fixedFeeMinor: fixedFee,
  );

  test('create, list sorted by name, update and logical delete', () async {
    final b = ok(await repo.create(draft(name: 'B Courier')));
    final a = ok(await repo.create(draft(name: 'A Courier', currency: 'DOP', perLb: 20000)));
    expect(b.id, isNotEmpty);
    expect((await repo.watchAll().first).map((c) => c.name), ['A Courier', 'B Courier']);

    ok(await repo.update(b.copyWith(name: 'Z Courier', perLbMinor: 400)));
    final list = await repo.watchAll().first;
    expect(list.map((c) => c.name), ['A Courier', 'Z Courier']);
    expect(list.last.perLbMinor, 400);

    ok(await repo.delete(a.id));
    expect((await repo.watchAll().first).map((c) => c.name), ['Z Courier']);
    final row = await (db.select(db.couriers)..where((c) => c.id.equals(a.id))).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.syncState, 1);
  });

  test('accepts USD and the base currency only', () async {
    expect(fieldErrors(await repo.create(draft(currency: 'EUR'))), contains('currencyCode'));
    ok(await repo.create(draft(currency: 'DOP')));
    ok(await repo.create(draft()));
  });

  test('validates name length and non-negative amounts', () async {
    expect(fieldErrors(await repo.create(draft(name: '   '))), contains('name'));
    expect(fieldErrors(await repo.create(draft(name: 'x' * 61))), contains('name'));
    expect(fieldErrors(await repo.create(draft(perLb: -1))), contains('perLbMinor'));
    expect(fieldErrors(await repo.create(draft(fixedFee: -1))), contains('fixedFeeMinor'));
    ok(await repo.create(draft(name: 'x' * 60, perLb: 0, fixedFee: 0)));
  });

  test('update and delete of a missing or deleted courier give NotFound', () async {
    final c = ok(await repo.create(draft()));
    ok(await repo.delete(c.id));
    expect(((await repo.update(c)) as Err).failure, isA<NotFoundFailure>());
    expect(((await repo.delete(c.id)) as Err).failure, isA<NotFoundFailure>());
    expect(((await repo.delete('nope')) as Err).failure, isA<NotFoundFailure>());
  });
}
