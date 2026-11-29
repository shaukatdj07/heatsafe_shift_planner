import 'package:equatable/equatable.dart';

import '../../../../domain/entities/sync_status.dart';
import 'effort_level.dart';
import 'time_window.dart';

class PlanTask extends Equatable {
  const PlanTask({
    required this.id,
    required this.userId,
    required this.planId,
    required this.name,
    required this.durationMinutes,
    required this.effort,
    required this.sortOrder,
    required this.updatedAt,
    required this.syncStatus,
    this.window,
  });

  final String id;
  final String userId;
  final String planId;
  final String name;
  final int durationMinutes;
  final EffortLevel effort;
  final TimeWindow? window;
  final int sortOrder;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  PlanTask copyWith({
    String? name,
    int? durationMinutes,
    EffortLevel? effort,
    TimeWindow? window,
    bool clearWindow = false,
  }) {
    return PlanTask(
      id: id,
      userId: userId,
      planId: planId,
      name: name ?? this.name,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      effort: effort ?? this.effort,
      window: clearWindow ? null : (window ?? this.window),
      sortOrder: sortOrder,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        planId,
        name,
        durationMinutes,
        effort,
        window,
        sortOrder,
        updatedAt,
        syncStatus,
      ];
}
