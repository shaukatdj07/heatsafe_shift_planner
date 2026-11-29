enum EffortLevel {
  light('Light'),
  moderate('Moderate'),
  heavy('Heavy');

  const EffortLevel(this.label);

  final String label;

  static EffortLevel fromStorage(String value) {
    return EffortLevel.values.firstWhere(
      (level) => level.name == value,
      orElse: () => EffortLevel.moderate,
    );
  }
}
