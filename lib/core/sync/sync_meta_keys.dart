/// `app_meta` keys written by the sync engine (local only, never uploaded).
abstract final class SyncMetaKeys {
  /// Last measured `server clock − device clock`, in ms.
  static const clockSkewMs = 'sync.clock_skew_ms';

  /// Highest `updated_at` stamp issued on this device, in ms.
  static const stampHighWaterMs = 'sync.stamp_hwm_ms';

  /// Device time of the last complete cycle, in ms.
  static const lastSuccessMs = 'sync.last_success_ms';

  /// Set while the first download of an account into this database has not
  /// finished: the database is not complete even if it already has a
  /// settings row, so the next setup resumes the pull.
  static const firstPullPending = 'sync.first_pull_pending';
}
