/// What opens «Pegar alerta» already filled. Travels in go_router's `extra`,
/// never in the URL. The page compares args by identity, so every share is its
/// own instance.
sealed class PasteAlertArgs {
  const PasteAlertArgs();

  /// Text shared to Finan.
  const factory PasteAlertArgs.text(String text) = PasteAlertTextArgs;

  /// An image shared to Finan, still waiting on the native side. Not `const`:
  /// two shares in a row must not look like the same one.
  factory PasteAlertArgs.sharedImage() = PasteAlertSharedImageArgs;
}

final class PasteAlertTextArgs extends PasteAlertArgs {
  const PasteAlertTextArgs(this.text);
  final String text;
}

final class PasteAlertSharedImageArgs extends PasteAlertArgs {
  PasteAlertSharedImageArgs();
}
