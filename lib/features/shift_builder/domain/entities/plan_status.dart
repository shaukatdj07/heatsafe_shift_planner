enum PlanStatus {
  draft('draft', 'Draft'),
  finalized('final', 'Final');

  const PlanStatus(this.storageName, this.label);

  final String storageName;
  final String label;

  static PlanStatus fromStorage(String value) {
    return PlanStatus.values.firstWhere(
      (status) => status.storageName == value,
      orElse: () => PlanStatus.draft,
    );
  }
}
