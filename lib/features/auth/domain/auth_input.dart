final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

/// Trimmed, lower-cased email, or null when it does not look like one.
String? normalizeEmail(String input) {
  final e = input.trim().toLowerCase();
  return _emailPattern.hasMatch(e) ? e : null;
}

/// The 6-digit code with spaces and hyphens removed, or null when it is not
/// exactly 6 digits.
String? normalizeOtp(String input) {
  final c = input.replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^\d{6}$').hasMatch(c) ? c : null;
}
