import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/features/feedback/data/bug_report_quota_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads back what it wrote and starts empty', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = BugReportQuotaStore(db);

    expect(await store.read(), isEmpty);
    await store.write([1, 2, 3]);
    expect(await store.read(), [1, 2, 3]);
    await store.write([]);
    expect(await store.read(), isEmpty);
  });
}
