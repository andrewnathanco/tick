/// The tabs of the settings sheet, in the order they show.
enum SettingsTab {
  /// The settings of the list showing.
  list('List'),

  /// Settings for the whole app.
  app('App');

  const SettingsTab(this.label);

  /// The tab's title.
  final String label;
}
