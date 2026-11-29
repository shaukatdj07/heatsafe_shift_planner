import 'package:flutter/material.dart';

import '../../domain/entities/sync_status.dart';
import 'status_pill.dart';

class SyncLabel extends StatelessWidget {
  const SyncLabel({required this.status, super.key});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == SyncStatus.synced) return const SizedBox.shrink();
    final failed = status == SyncStatus.failed;
    return StatusPill(
      tone: failed ? PillTone.high : PillTone.caution,
      icon: failed ? Icons.sync_problem_outlined : Icons.cloud_upload_outlined,
      label: failed ? 'Sync failed, will retry' : 'Waiting to sync',
    );
  }
}
