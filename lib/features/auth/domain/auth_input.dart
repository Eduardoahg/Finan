final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

/// Trimmed, lower-cased email, or null when it does not look like one.
String? normalizeEmail(String input) {
  final e = input.trim().toLowerCase();
  if (e.length > 254) return null;
  return _emailPattern.hasMatch(e) ? e : null;
}

/// The 6-digit code with spaces and hyphens removed, or null when it is not
/// exactly 6 digits.
String? normalizeOtp(String input) {
  final c = input.replaceAll(RegExp('[\\s\\-\\u2010\\u2011\\u2012\\u2013\\u2014\\u2212]'), '');
  return RegExp(r'^\d{6}$').hasMatch(c) ? c : null;
}
