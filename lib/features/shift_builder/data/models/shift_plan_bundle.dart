import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/plan_status.dart';
import '../../domain/shift_time.dart';
import 'shift_plan_model.dart';

typedef PlanChildRow = Map<String, Object?>;

class ShiftPlanBundle {
  const ShiftPlanBundle({
    required this.plan,
    required this.updatedAt,
    this.tasks = const [],
    this.blocks = const [],
    this.actuals = const [],
  });

  final ShiftPlanModel plan;
  final int updatedAt;
  final List<PlanChildRow> tasks;
  final List<PlanChildRow> blocks;
  final List<PlanChildRow> actuals;

  factory ShiftPlanBundle.fromFirestore(Map<String, dynamic> data) {
    final updatedAt = (data['updatedAt'] as num).toInt();
    return ShiftPlanBundle(
      updatedAt: updatedAt,
      plan: ShiftPlanModel(
        id: data['id'] as String,
        userId: data['userId'] as String,
        siteId: data['siteId'] as String,
        profileId: data['profileId'] as String?,
        name: data['name'] as String,
        crewNote: data['crewNote'] as String?,
        planDate: DateTime.parse(data['planDate'] as String),
        startMinutes: (data['startMinutes'] as num).toInt(),
        endMinutes: (data['endMinutes'] as num).toInt(),
        status: PlanStatus.fromStorage(data['status'] as String),
        forecastFetchedAt: (data['forecastFetchedAt'] as num?)?.toInt(),
        createdAt: (data['createdAt'] as num).toInt(),
        updatedAt: updatedAt,
        syncStatus: SyncStatus.synced,
        isDeleted: data['isDeleted'] as bool? ?? false,
      ),
      tasks: _rows(data['tasks']),
      blocks: _rows(data['blocks']),
      actuals: _rows(data['actuals']),
    );
  }

  Map<String, Object?> toFirestore() {
    return {
      'id': plan.id,
      'userId': plan.userId,
      'siteId': plan.siteId,
      'profileId': plan.profileId,
      'name': plan.name,
      'crewNote': plan.crewNote,
      'planDate': ShiftTime.dateKey(plan.planDate),
      'startMinutes': plan.startMinutes,
      'endMinutes': plan.endMinutes,
      'status': plan.status.storageName,
      'forecastFetchedAt': plan.forecastFetchedAt,
      'createdAt': plan.createdAt,
      'updatedAt': updatedAt,
      'isDeleted': plan.isDeleted,
      'tasks': tasks,
      'blocks': blocks,
      'actuals': actuals,
    };
  }

  ShiftPlanBundle copyWith({ShiftPlanModel? plan}) {
    return ShiftPlanBundle(
      plan: plan ?? this.plan,
      updatedAt: updatedAt,
      tasks: tasks,
      blocks: blocks,
      actuals: actuals,
    );
  }

  static List<PlanChildRow> _rows(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value) Map<String, Object?>.from(item as Map),
    ];
  }
}
