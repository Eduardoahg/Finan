import 'package:freezed_annotation/freezed_annotation.dart';

part 'appearance.freezed.dart';

/// Parts of the home page, in their original order.
enum HomeSection {
  netWorth,
  month,
  byType,
  inbox,
  insights,
  loanAlerts,
  cardPayments,
  week,
  recent,
}

/// How this device shows the app, for any account.
@freezed
abstract class Appearance with _$Appearance {
  const factory Appearance({
    /// Name of the accent color. An unknown one shows as the original.
    @Default('forest') String accent,

    /// Every section once, in the chosen order.
    @Default(HomeSection.values) List<HomeSection> sections,
    @Default(<HomeSection>{}) Set<HomeSection> hidden,
  }) = _Appearance;

  const Appearance._();

  static const original = Appearance();

  List<HomeSection> get visible => [
    for (final s in sections)
      if (!hidden.contains(s)) s,
  ];

  Appearance toggled(HomeSection section) => copyWith(
    hidden: hidden.contains(section) ? ({...hidden}..remove(section)) : {...hidden, section},
  );

  /// [section] one place up or down; unchanged at the ends.
  Appearance moved(HomeSection section, {required bool up}) {
    final from = sections.indexOf(section);
    final to = up ? from - 1 : from + 1;
    if (from < 0 || to < 0 || to >= sections.length) return this;
    final next = [...sections]..removeAt(from);
    return copyWith(sections: next..insert(to, section));
  }

  /// [saved] without repeats, plus the sections it lacks (a newer version may
  /// add some), each after the one that precedes it originally.
  static List<HomeSection> complete(Iterable<HomeSection> saved) {
    final result = saved.toSet().toList();
    for (final section in HomeSection.values) {
      if (result.contains(section)) continue;
      final before = section.index == 0
          ? -1
          : result.indexOf(HomeSection.values[section.index - 1]);
      result.insert(before + 1, section);
    }
    return result;
  }
}
