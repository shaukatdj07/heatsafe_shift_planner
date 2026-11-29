import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../domain/entities/effort_level.dart';
import '../../domain/entities/plan_task.dart';
import '../../domain/entities/time_window.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/validators/task_validators.dart';
import '../datasources/task_local_data_source.dart';
import '../models/task_model.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({
    required TaskLocalDataSource local,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  })  : _local = local,
        _uuid = uuid,
        _clock = clock ?? DateTime.now;

  final TaskLocalDataSource _local;
  final Uuid _uuid;
  final DateTime Function() _clock;

  @override
  Future<List<PlanTask>> getTasks({
    required String userId,
    required String planId,
  }) {
    return _guardLocal(() async {
      final models = await _local.getActive(userId, planId);
      return models.map((model) => model.toEntity()).toList();
    });
  }

  @override
  Future<PlanTask> addTask({
    required ShiftPlan plan,
    required String name,
    required int durationMinutes,
    required EffortLevel effort,
    TimeWindow? window,
  }) {
    return _guardLocal(() async {
      final cleanName = name.trim();
      final existing = await _local.getActive(plan.userId, plan.id);
      _validate(
        plan: plan,
        name: cleanName,
        durationMinutes: durationMinutes,
        window: window,
        otherTasksMinutes: _sum(existing),
      );
      final nextOrder = existing.isEmpty
          ? 0
          : existing.map((task) => task.sortOrder).reduce(math.max) + 1;
      final model = TaskModel(
        id: _uuid.v4(),
        userId: plan.userId,
        planId: plan.id,
        name: cleanName,
        durationMinutes: durationMinutes,
        effort: effort,
        window: window,
        sortOrder: nextOrder,
        updatedAt: _clock().millisecondsSinceEpoch,
        syncStatus: SyncStatus.pending,
        isDeleted: false,
      );
      await _local.upsert(model);
      return model.toEntity();
    });
  }

  @override
  Future<PlanTask> updateTask({
    required ShiftPlan plan,
    required PlanTask task,
  }) {
    return _guardLocal(() async {
      final current = await _local.getById(plan.userId, task.id);
      if (current == null || current.isDeleted || current.planId != plan.id) {
        throw const DatabaseFailure('This task no longer exists.');
      }
      final cleanName = task.name.trim();
      final siblings = await _local.getActive(plan.userId, plan.id);
      _validate(
        plan: plan,
        name: cleanName,
        durationMinutes: task.durationMinutes,
        window: task.window,
        otherTasksMinutes: _sum(siblings.where((item) => item.id != task.id)),
      );
      final updated = current.copyWith(
        name: cleanName,
        durationMinutes: task.durationMinutes,
        effort: task.effort,
        window: task.window,
        clearWindow: task.window == null,
        updatedAt: math.max(_clock().millisecondsSinceEpoch, current.updatedAt + 1),
        syncStatus: SyncStatus.pending,
      );
      await _local.upsert(updated);
      return updated.toEntity();
    });
  }

  @override
  Future<void> deleteTask({required String userId, required String taskId}) {
    return _guardLocal(() async {
      final current = await _local.getById(userId, taskId);
      if (current == null || current.isDeleted) return;
      await _local.upsert(
        current.copyWith(
          isDeleted: true,
          updatedAt: math.max(_clock().millisecondsSinceEpoch, current.updatedAt + 1),
          syncStatus: SyncStatus.pending,
        ),
      );
    });
  }

  @override
  Future<void> reorderTasks({
    required String userId,
    required String planId,
    required List<String> orderedIds,
  }) {
    return _guardLocal(() async {
      final active = await _local.getActive(userId, planId);
      final sameTasks = active.length == orderedIds.length &&
          active.map((task) => task.id).toSet().containsAll(orderedIds);
      if (!sameTasks) {
        throw const ValidationFailure(
          'The task list changed. Reload the plan and try again.',
        );
      }
      final byId = {for (final task in active) task.id: task};
      final now = _clock().millisecondsSinceEpoch;
      final changed = <TaskModel>[];
      for (var index = 0; index < orderedIds.length; index++) {
        final task = byId[orderedIds[index]]!;
        if (task.sortOrder == index) continue;
        changed.add(
          task.copyWith(
            sortOrder: index,
            updatedAt: math.max(now, task.updatedAt + 1),
            syncStatus: SyncStatus.pending,
          ),
        );
      }
      if (changed.isNotEmpty) await _local.upsertAll(changed);
    });
  }

  int _sum(Iterable<TaskModel> tasks) =>
      tasks.fold(0, (total, task) => total + task.durationMinutes);

  void _validate({
    required ShiftPlan plan,
    required String name,
    required int durationMinutes,
    required TimeWindow? window,
    required int otherTasksMinutes,
  }) {
    final nameError = TaskValidators.name(name);
    if (nameError != null) throw ValidationFailure(nameError);
    final durationError = TaskValidators.durationMinutes(
      durationMinutes,
      shiftMinutes: plan.durationMinutes,
    );
    if (durationError != null) throw ValidationFailure(durationError);
    if (window != null) {
      final windowError = TaskValidators.window(
        startMinutes: window.startMinutes,
        endMinutes: window.endMinutes,
        durationMinutes: durationMinutes,
        shiftStartMinutes: plan.startMinutes,
        shiftEndMinutes: plan.endMinutes,
      );
      if (windowError != null) throw ValidationFailure(windowError);
    }
    final fitError = TaskValidators.totalFit(
      otherTasksMinutes: otherTasksMinutes,
      durationMinutes: durationMinutes,
      shiftMinutes: plan.durationMinutes,
    );
    if (fitError != null) throw ValidationFailure(fitError);
  }

  Future<T> _guardLocal<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException {
      throw const DatabaseFailure();
    }
  }
}
