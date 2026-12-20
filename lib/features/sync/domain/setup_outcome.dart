/// Result of preparing the local database of an account on this device
/// (spec §5.2). Only [SetupReady] lets the app open the account database.
sealed class SetupOutcome {
  const SetupOutcome();
}

/// The account database is complete: adopted, seeded, downloaded or already
/// on the device.
final class SetupReady extends SetupOutcome {
  const SetupReady({this.hiddenLocalData = false});

  /// The account was just downloaded onto a device that also holds data from
  /// before accounts, which nobody adopted: it stays there, out of sight.
  final bool hiddenLocalData;
}

/// The first sign-in of this account on this device needs the server (to
/// decide whether the account has data, or to finish downloading it) and the
/// server is out of reach.
final class SetupNeedsConnection extends SetupOutcome {
  const SetupNeedsConnection();
}

/// Preparing failed for a reason other than the connection (for example the
/// local copy of the pre-account data could not be written). Nothing was
/// claimed; retrying starts over.
final class SetupFailed extends SetupOutcome {
  const SetupFailed();
}
