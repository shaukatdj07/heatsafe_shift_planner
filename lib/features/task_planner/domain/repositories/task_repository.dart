import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../entities/effort_level.dart';
import '../entities/plan_task.dart';
import '../entities/time_window.dart';

abstract interface class TaskRepository {
  Future<List<PlanTask>> getTasks({
    required String userId,
    required String planId,
  });

  Future<PlanTask> addTask({
    required ShiftPlan plan,
    required String name,
    required int durationMinutes,
    required EffortLevel effort,
    TimeWindow? window,
  });

  Future<PlanTask> updateTask({
    required ShiftPlan plan,
    required PlanTask task,
  });

  Future<void> deleteTask({required String userId, required String taskId});

  Future<void> reorderTasks({
    required String userId,
    required String planId,
    required List<String> orderedIds,
  });
}
