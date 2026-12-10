/// Formats basis points (1 % = 100 bp) as a percent number with integer
/// math only: `1200` -> `12`, `1250` -> `12,5`, `5` -> `0,05`. The sign is
/// dropped; callers say "subió" or "bajó".
String formatBpPercent(int bp) {
  final abs = bp.abs();
  final whole = abs ~/ 100;
  final fraction = (abs % 100).toString().padLeft(2, '0').replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole,$fraction';
}
