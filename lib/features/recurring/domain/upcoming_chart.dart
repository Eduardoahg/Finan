/// Chart shown in the "Próximos" view.
enum UpcomingChart {
  projection,
  calendar,
  byCategory;

  /// Stored value in `app_meta`; null when [name] is unknown.
  static UpcomingChart? tryParse(String? name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    return null;
  }
}
