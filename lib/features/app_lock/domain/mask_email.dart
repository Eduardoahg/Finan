/// [email] for a screen anybody may see: its first letter and the domain.
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at < 1) return '•••';
  return '${at > 1 ? email[0] : ''}•••${email.substring(at)}';
}
