import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/effort_level.dart';
import '../../domain/entities/plan_task.dart';
import '../../domain/entities/time_window.dart';

class TaskModel {
  const TaskModel({
    required this.id,
    required this.userId,
    required this.planId,
    required this.name,
    required this.durationMinutes,
    required this.effort,
    required this.sortOrder,
    required this.updatedAt,
    required this.syncStatus,
    required this.isDeleted,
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
  final int updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;

  factory TaskModel.fromMap(Map<String, Object?> map) {
    return TaskModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      planId: map['plan_id']! as String,
      name: map['name']! as String,
      durationMinutes: (map['duration_minutes']! as num).toInt(),
      effort: EffortLevel.fromStorage(map['effort_level']! as String),
      window: TimeWindow.decode(map['planned_start'] as String?),
      sortOrder: (map['sort_order']! as num).toInt(),
      updatedAt: (map['updated_at']! as num).toInt(),
      syncStatus: SyncStatus.fromName(map['sync_status']! as String),
      isDeleted: (map['is_deleted']! as num).toInt() == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'plan_id': planId,
      'name': name,
      'duration_minutes': durationMinutes,
      'effort_level': effort.name,
      'planned_start': window?.encode(),
      'sort_order': sortOrder,
      'updated_at': updatedAt,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  TaskModel copyWith({
    String? name,
    int? durationMinutes,
    EffortLevel? effort,
    TimeWindow? window,
    bool clearWindow = false,
    int? sortOrder,
    int? updatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
  }) {
    return TaskModel(
      id: id,
      userId: userId,
      planId: planId,
      name: name ?? this.name,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      effort: effort ?? this.effort,
      window: clearWindow ? null : (window ?? this.window),
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  PlanTask toEntity() {
    return PlanTask(
      id: id,
      userId: userId,
      planId: planId,
      name: name,
      durationMinutes: durationMinutes,
      effort: effort,
      window: window,
      sortOrder: sortOrder,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt),
      syncStatus: syncStatus,
    );
  }
}
