/// Neutralizes CSV/formula injection (OWASP): a cell that a spreadsheet
/// could evaluate as a formula is prefixed with `'`. Plain numbers such as
/// `-12.50` are left untouched.
String neutralizeCsvCell(String value) {
  if (value.isEmpty) return value;
  if (RegExp(r'^-?\d+([.,]\d+)?$').hasMatch(value)) return value;
  const dangerous = ['=', '+', '-', '@', '\t', '\r'];
  return dangerous.contains(value[0]) ? "'$value" : value;
}

/// Removes control characters and trims/limits imported text.
String sanitizeImportedText(String value, {int maxLength = 120}) {
  final clean = value.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ').trim();
  final collapsed = clean.replaceAll(RegExp(r'\s{2,}'), ' ');
  return collapsed.length > maxLength ? collapsed.substring(0, maxLength) : collapsed;
}
