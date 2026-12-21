import 'dart:convert';

import 'package:finan_app/features/inbox/domain/pending_draft.dart';
import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:flutter_test/flutter_test.dart';

const _draft = PendingDraft(
  kind: AlertKind.expense,
  amountMinor: 64998,
  currencyCode: 'DOP',
  occurredOn: '2026-12-19',
  dateFromAlert: true,
  accountId: 'card-1',
  last4: '1111',
  description: 'HELADOS DEMO',
  bankName: 'Banco Popular',
  confidenceBp: 9500,
  possibleDuplicate: false,
);

Map<String, Object?> _json() =>
    jsonDecode(PendingDraftCodec.encode(_draft)) as Map<String, Object?>;

void main() {
  test('round trip keeps every field', () {
    expect(PendingDraftCodec.decode(PendingDraftCodec.encode(_draft)), _draft);
  });

  test('round trip with nulls', () {
    final d = _draft.copyWith(accountId: null, last4: null, bankName: null, toAccountId: null);
    expect(PendingDraftCodec.decode(PendingDraftCodec.encode(d)), d);
  });

  test('unknown key is rejected', () {
    expect(PendingDraftCodec.decode(jsonEncode({..._json(), 'cmd': 'approve'})), isNull);
  });

  test('amount as text is rejected', () {
    expect(PendingDraftCodec.decode(jsonEncode({..._json(), 'amountMinor': '12'})), isNull);
  });

  test('zero amount is rejected', () {
    expect(PendingDraftCodec.decode(jsonEncode({..._json(), 'amountMinor': 0})), isNull);
  });

  test('impossible date is rejected', () {
    expect(PendingDraftCodec.decode(jsonEncode({..._json(), 'occurredOn': '2026-13-01'})), isNull);
  });

  test('future version is rejected', () {
    expect(PendingDraftCodec.decode(jsonEncode({..._json(), 'v': 2})), isNull);
  });

  test('oversized payload is rejected', () {
    expect(PendingDraftCodec.decode(jsonEncode({..._json(), 'description': 'x' * 5000})), isNull);
  });

  test('not json at all is rejected', () {
    expect(PendingDraftCodec.decode('{oops'), isNull);
  });
}
