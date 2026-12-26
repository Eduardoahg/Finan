import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/money/money.dart';
import 'read_alert.dart';

part 'pending_draft.freezed.dart';

/// The proposed movement of one review-inbox item, stored as JSON in
/// `pending_items.payload_json`.
@freezed
abstract class PendingDraft with _$PendingDraft {
  const factory PendingDraft({
    required AlertKind kind,
    required int amountMinor,
    required String currencyCode,

    /// Local date `YYYY-MM-DD`.
    required String occurredOn,

    /// False when the alert had no date and today was used.
    required bool dateFromAlert,
    String? accountId,
    String? toAccountId,
    String? last4,
    required String description,
    String? bankName,
    required int confidenceBp,
    required bool possibleDuplicate,

    /// Category suggested from the history of that shop. It may be gone by
    /// now: check it is still a live expense category before using it.
    String? categoryId,
  }) = _PendingDraft;
}

/// Strict JSON codec for [PendingDraft]. The stored payload is treated as
/// untrusted: [decode] rejects unknown keys, wrong types, out-of-range
/// values, other versions and oversized input.
abstract final class PendingDraftCodec {
  static const version = 2;

  /// The version without `categoryId`, still read.
  static const _withoutCategory = 1;
  static const maxBytes = 4096;

  static const _keys = {
    'v',
    'kind',
    'amountMinor',
    'currencyCode',
    'occurredOn',
    'dateFromAlert',
    'accountId',
    'toAccountId',
    'last4',
    'description',
    'bankName',
    'confidenceBp',
    'possibleDuplicate',
    'categoryId',
  };

  static String encode(PendingDraft d) => jsonEncode({
    'v': version,
    'kind': d.kind.name,
    'amountMinor': d.amountMinor,
    'currencyCode': d.currencyCode,
    'occurredOn': d.occurredOn,
    'dateFromAlert': d.dateFromAlert,
    'accountId': d.accountId,
    'toAccountId': d.toAccountId,
    'last4': d.last4,
    'description': d.description,
    'bankName': d.bankName,
    'confidenceBp': d.confidenceBp,
    'possibleDuplicate': d.possibleDuplicate,
    'categoryId': d.categoryId,
  });

  static PendingDraft? decode(String json) {
    if (utf8.encode(json).length > maxBytes) return null;
    final Object? raw;
    try {
      raw = jsonDecode(json);
    } on FormatException {
      return null;
    }
    if (raw is! Map<String, Object?>) return null;
    if (!_keys.containsAll(raw.keys)) return null;
    final v = raw['v'];
    if (v != version && (v != _withoutCategory || raw.containsKey('categoryId'))) return null;

    final kind = AlertKind.values.asNameMap()[raw['kind']];
    final amount = raw['amountMinor'];
    final currency = raw['currencyCode'];
    final occurredOn = raw['occurredOn'];
    final dateFromAlert = raw['dateFromAlert'];
    final description = raw['description'];
    final confidence = raw['confidenceBp'];
    final duplicate = raw['possibleDuplicate'];
    if (kind == null ||
        amount is! int ||
        amount <= 0 ||
        amount > kMaxAbsMinor ||
        currency is! String ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
        occurredOn is! String ||
        !_isDate(occurredOn) ||
        dateFromAlert is! bool ||
        description is! String ||
        confidence is! int ||
        confidence < 0 ||
        confidence > 10000 ||
        duplicate is! bool) {
      return null;
    }
    final accountId = raw['accountId'];
    final toAccountId = raw['toAccountId'];
    final last4 = raw['last4'];
    final bankName = raw['bankName'];
    final categoryId = raw['categoryId'];
    if ((accountId != null && accountId is! String) ||
        (toAccountId != null && toAccountId is! String) ||
        (last4 != null && (last4 is! String || !RegExp(r'^\d{4}$').hasMatch(last4))) ||
        (bankName != null && bankName is! String) ||
        (categoryId != null && categoryId is! String)) {
      return null;
    }
    return PendingDraft(
      kind: kind,
      amountMinor: amount,
      currencyCode: currency,
      occurredOn: occurredOn,
      dateFromAlert: dateFromAlert,
      accountId: accountId as String?,
      toAccountId: toAccountId as String?,
      last4: last4 as String?,
      description: description,
      bankName: bankName as String?,
      confidenceBp: confidence,
      possibleDuplicate: duplicate,
      categoryId: categoryId as String?,
    );
  }

  static bool _isDate(String s) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
    if (m == null) return false;
    final y = int.parse(m.group(1)!), mo = int.parse(m.group(2)!), d = int.parse(m.group(3)!);
    final date = DateTime.utc(y, mo, d);
    return date.year == y && date.month == mo && date.day == d;
  }
}
