import 'dates.dart';

/// `updated_at` of rows the app generates by itself (recurring occurrences,
/// card plan installments, interest-only rows), as opposed to rows a person
/// writes.
///
/// Two devices may generate the same row (same deterministic id), one of them
/// late and from stale data. Last-write-wins must then keep whatever the user
/// did on the other device, so a generated row never carries "now": its stamp
/// depends only on what it was generated from.
abstract final class GeneratedStamp {
  /// For rows with the app's own defaults (seeded settings and categories,
  /// categories it creates when it needs them): older than any edit.
  static final int defaults = DateTime.utc(2000).millisecondsSinceEpoch;

  /// The moment [dueOn] (`YYYY-MM-DD`) begins in the first time zone to reach
  /// it (UTC+14), so it is in the past wherever the row is already due; or
  /// [sourceUpdatedAt], the stamp of the rule or loan it was generated from,
  /// if that is earlier. The second term makes a row built from an edited
  /// source outrank the same row built from the source before the edit, and
  /// keeps rows generated ahead of their due date out of the future.
  static int of({required String dueOn, required int sourceUpdatedAt}) {
    final d = LocalDates.parse(dueOn);
    final begins = DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).subtract(const Duration(hours: 14)).millisecondsSinceEpoch;
    return begins < sourceUpdatedAt ? begins : sourceUpdatedAt;
  }

  /// Stamp for a change the app makes by itself to an existing row: one past
  /// its own, so it beats the version it was made from and loses to any edit
  /// of the user made elsewhere since.
  static int after(int updatedAt) => updatedAt + 1;
}
