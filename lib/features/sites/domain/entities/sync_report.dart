class SyncReport {
  const SyncReport({
    this.pushed = 0,
    this.pulled = 0,
    this.conflicts = 0,
    this.failed = 0,
  });

  final int pushed;
  final int pulled;
  final int conflicts;
  final int failed;
}
