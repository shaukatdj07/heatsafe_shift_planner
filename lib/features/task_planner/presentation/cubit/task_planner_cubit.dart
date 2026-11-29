import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../domain/entities/effort_level.dart';
import '../../domain/entities/plan_task.dart';
import '../../domain/entities/time_window.dart';
import '../../domain/repositories/task_repository.dart';
import 'task_planner_state.dart';

class TaskPlannerCubit extends Cubit<TaskPlannerState> {
  TaskPlannerCubit({
    required TaskRepository repository,
    required ShiftPlan plan,
  })  : _repository = repository,
        _plan = plan,
        super(const TaskPlannerState()) {
    unawaited(load());
  }

  final TaskRepository _repository;
  final ShiftPlan _plan;

  ShiftPlan get plan => _plan;

  int get remainingMinutes => _plan.durationMinutes - state.totalMinutes;

  Future<void> load() async {
    if (state.status != TaskPlannerStatus.loaded) {
      emit(const TaskPlannerState());
    }
    try {
      final tasks = await _fetch();
      if (isClosed) return;
      emit(
        state.copyWith(
          status: TaskPlannerStatus.loaded,
          tasks: tasks,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: TaskPlannerStatus.failed,
          errorMessage: failure.message,
        ),
      );
    }
  }

  Future<bool> addTask({
    required String name,
    required int durationMinutes,
    required EffortLevel effort,
    TimeWindow? window,
  }) {
    return _save(
      () => _repository.addTask(
        plan: _plan,
        name: name,
        durationMinutes: durationMinutes,
        effort: effort,
        window: window,
      ),
    );
  }

  Future<bool> updateTask(PlanTask task) {
    return _save(() => _repository.updateTask(plan: _plan, task: task));
  }

  Future<void> deleteTask(String taskId) async {
    try {
      await _repository.deleteTask(userId: _plan.userId, taskId: taskId);
      final tasks = await _fetch();
      if (isClosed) return;
      emit(
        state.copyWith(tasks: tasks, notice: 'Task deleted.', clearError: true),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: failure.message));
    }
  }

  Future<void> moveTask(int index, int delta) async {
    final target = index + delta;
    final tasks = state.tasks;
    if (index < 0 || index >= tasks.length) return;
    if (target < 0 || target >= tasks.length) return;
    final ids = tasks.map((task) => task.id).toList();
    final moved = ids.removeAt(index);
    ids.insert(target, moved);
    try {
      await _repository.reorderTasks(
        userId: _plan.userId,
        planId: _plan.id,
        orderedIds: ids,
      );
      final reloaded = await _fetch();
      if (isClosed) return;
      emit(state.copyWith(tasks: reloaded, clearError: true));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: failure.message));
    }
  }

  void clearSaveError() => emit(state.copyWith(clearSaveError: true));

  void consumeNotice() => emit(state.copyWith(clearNotice: true));

  Future<List<PlanTask>> _fetch() {
    return _repository.getTasks(userId: _plan.userId, planId: _plan.id);
  }

  Future<bool> _save(Future<PlanTask> Function() action) async {
    if (state.isSaving) return false;
    emit(state.copyWith(isSaving: true, clearSaveError: true));
    try {
      await action();
      final tasks = await _fetch();
      if (isClosed) return true;
      emit(
        state.copyWith(
          isSaving: false,
          status: TaskPlannerStatus.loaded,
          tasks: tasks,
          notice: 'Task saved.',
          clearError: true,
        ),
      );
      return true;
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false, saveError: failure.message));
      }
      return false;
    }
  }
}
