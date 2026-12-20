/// Gives the page time to show that it is working: on Web the key is computed
/// in the same thread and freezes it.
Future<void> letPaint() => Future<void>.delayed(const Duration(milliseconds: 50));
