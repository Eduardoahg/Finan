/// FNV-1a 32-bit over UTF-16 code units (two bytes each). Non-reversible
/// change detector and id source, not security.
int fnv1a32(String text) {
  var h = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    h = _mul((h ^ (unit & 0xff)) & 0xffffffff);
    h = _mul((h ^ (unit >> 8)) & 0xffffffff);
  }
  return h;
}

/// Positive 31-bit notification id derived from [text].
int noticeIdOf(String text) => fnv1a32(text) & 0x7fffffff;

/// `h * 0x01000193 mod 2^32` without exceeding 2^53 (Web ints).
int _mul(int h) => ((h << 24) + h * 0x193) & 0xffffffff;
