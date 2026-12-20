/// How the cloud part of the app started.
enum CloudStart {
  /// Not configured in this build: the app works on this device only.
  off,

  /// Configured and initialized, with or without a connection.
  ready,

  /// Configured, but it could not start. The app must not open any database:
  /// it does not know whose data to show.
  failed,
}
