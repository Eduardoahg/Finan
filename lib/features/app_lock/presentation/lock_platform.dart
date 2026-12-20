import 'package:flutter/foundation.dart';

/// Whether the app lives in a window that can lose the focus and stay in
/// view.
bool get isWindowedPlatform => kIsWeb || defaultTargetPlatform == TargetPlatform.windows;
