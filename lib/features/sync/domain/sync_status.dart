/// What Más > Cuenta shows about sync (spec §5.5).
class SyncStatus {
  const SyncStatus({this.lastSuccess, this.pending = 0, this.rejected = 0, this.running = false});

  /// End of the last complete cycle (device time); null if none yet.
  final DateTime? lastSuccess;

  /// Rows waiting for upload.
  final int pending;

  /// Rows the server refused for good.
  final int rejected;

  /// Whether a cycle is under way.
  final bool running;

  @override
  bool operator ==(Object other) =>
      other is SyncStatus &&
      other.lastSuccess == lastSuccess &&
      other.pending == pending &&
      other.rejected == rejected &&
      other.running == running;

  @override
  int get hashCode => Object.hash(lastSuccess, pending, rejected, running);
}
