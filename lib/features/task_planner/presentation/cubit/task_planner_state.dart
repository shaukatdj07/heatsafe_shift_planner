import 'package:equatable/equatable.dart';

import '../../domain/entities/plan_task.dart';

enum TaskPlannerStatus { loading, loaded, failed }

class TaskPlannerState extends Equatable {
  const TaskPlannerState({
    this.status = TaskPlannerStatus.loading,
    this.tasks = const [],
    this.isSaving = false,
    this.errorMessage,
    this.saveError,
    this.notice,
  });

  final TaskPlannerStatus status;
  final List<PlanTask> tasks;
  final bool isSaving;
  final String? errorMessage;
  final String? saveError;
  final String? notice;

  int get totalMinutes =>
      tasks.fold(0, (total, task) => total + task.durationMinutes);

  TaskPlannerState copyWith({
    TaskPlannerStatus? status,
    List<PlanTask>? tasks,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? saveError,
    bool clearSaveError = false,
    String? notice,
    bool clearNotice = false,
  }) {
    return TaskPlannerState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }

  @override
  List<Object?> get props => [
        status,
        tasks,
        isSaving,
        errorMessage,
        saveError,
        notice,
      ];
}
