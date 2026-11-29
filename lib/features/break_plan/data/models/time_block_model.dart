import '../../../../domain/entities/sync_status.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../task_planner/domain/entities/effort_level.dart';
import '../../domain/entities/risk_level.dart';
import '../../domain/entities/schedule_block.dart';

class TimeBlockModel {
  const TimeBlockModel({
    required this.id,
    required this.userId,
    required this.planId,
    required this.block,
    required this.sortOrder,
    required this.updatedAt,
    required this.syncStatus,
  });

  final String id;
  final String userId;
  final String planId;
  final ScheduleBlock block;
  final int sortOrder;
  final int updatedAt;
  final SyncStatus syncStatus;

  factory TimeBlockModel.fromMap(Map<String, Object?> map) {
    final effort = map['effort_level'] as String?;
    return TimeBlockModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      planId: map['plan_id']! as String,
      block: ScheduleBlock(
        type: (map['block_type']! as String) == 'break' ? BlockType.rest : BlockType.work,
        startMinutes: ShiftTime.parse(map['start_time']! as String) ?? 0,
        endMinutes: ShiftTime.parse(map['end_time']! as String) ?? 0,
        taskId: map['task_id'] as String?,
        taskName: map['task_name'] as String?,
        effort: effort == null ? null : EffortLevel.fromStorage(effort),
        risk: RiskLevel.fromName(map['risk_level']! as String),
        reason: map['flag_reason'] as String?,
        hydrationPrompt: map['hydration_prompt'] as String?,
        suggestedMinutes: (map['suggested_minutes'] as num?)?.toInt(),
        isEdited: (map['is_edited']! as num).toInt() == 1,
      ),
      sortOrder: (map['sort_order']! as num).toInt(),
      updatedAt: (map['updated_at']! as num).toInt(),
      syncStatus: SyncStatus.fromName(map['sync_status']! as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'plan_id': planId,
      'block_type': block.isRest ? 'break' : 'work',
      'start_time': ShiftTime.format(block.startMinutes),
      'end_time': ShiftTime.format(block.endMinutes),
      'task_id': block.taskId,
      'task_name': block.taskName,
      'effort_level': block.effort?.name,
      'risk_level': block.risk.name,
      'flag_reason': block.reason,
      'hydration_prompt': block.hydrationPrompt,
      'suggested_minutes': block.suggestedMinutes,
      'is_edited': block.isEdited ? 1 : 0,
      'sort_order': sortOrder,
      'updated_at': updatedAt,
      'sync_status': syncStatus.name,
      'is_deleted': 0,
    };
  }
}
