/// One version of a row waiting for upload. Stamps are monotonic, so editing
/// the row again gives a different value.
typedef PendingRow = ({String table, String id, int updatedAt});
