/// What opens «Pegar alerta» already filled. Travels in go_router's `extra`,
/// never in the URL.
sealed class PasteAlertArgs {
  const PasteAlertArgs();

  /// Text shared to Finan.
  const factory PasteAlertArgs.text(String text) = PasteAlertTextArgs;

  /// An image shared to Finan, still waiting on the native side.
  const factory PasteAlertArgs.sharedImage() = PasteAlertSharedImageArgs;
}

final class PasteAlertTextArgs extends PasteAlertArgs {
  const PasteAlertTextArgs(this.text);
  final String text;
}

final class PasteAlertSharedImageArgs extends PasteAlertArgs {
  const PasteAlertSharedImageArgs();
}
