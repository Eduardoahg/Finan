/// What the system lets Finan's notices do.
enum NoticeAccess {
  /// The user or the system turned them off: none shows.
  blocked,

  /// They show, but Android may delay them up to an hour.
  late,

  /// They show at their time.
  punctual,
}
