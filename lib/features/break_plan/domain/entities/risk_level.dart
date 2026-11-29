enum RiskLevel {
  normal('Normal'),
  caution('Caution'),
  highCaution('High caution');

  const RiskLevel(this.label);

  final String label;

  static RiskLevel highest(RiskLevel a, RiskLevel b) => a.index >= b.index ? a : b;

  static RiskLevel fromName(String name) {
    return RiskLevel.values.firstWhere(
      (level) => level.name == name,
      orElse: () => RiskLevel.normal,
    );
  }
}
