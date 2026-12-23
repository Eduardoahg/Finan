/// Steps of the tutorial, in order. All but [welcome] point at a real button
/// of the app.
enum TutorialStep {
  welcome(null),
  accounts(2),
  transactions(1),
  reports(3),
  inbox(4),
  otherOptions(4),
  settings(4),
  privacy(0),

  /// Creates the first account, or the next transaction of who has one.
  start(0);

  const TutorialStep(this.tab);

  /// Tab of the main navigation where the step happens; null to stay.
  final int? tab;

  TutorialStep? get next => this == values.last ? null : values[index + 1];
  TutorialStep? get previous => index == 0 ? null : values[index - 1];
}
