import 'package:equatable/equatable.dart';

import '../../domain/entities/shift_plan.dart';
import '../../domain/shift_time.dart';
import '../../domain/validators/shift_validators.dart';

class ShiftBuilderState extends Equatable {
  const ShiftBuilderState({
    required this.date,
    required this.startMinutes,
    required this.endMinutes,
    this.isSaving = false,
    this.errorMessage,
    this.coverageMessage,
    this.savedPlan,
    this.taskCount = 0,
    this.taskMinutes = 0,
  });

  final DateTime date;
  final int startMinutes;
  final int endMinutes;
  final bool isSaving;
  final String? errorMessage;
  final String? coverageMessage;
  final ShiftPlan? savedPlan;
  final int taskCount;
  final int taskMinutes;

  String? get tasksError {
    if (timeError != null || taskMinutes <= durationMinutes) return null;
    return 'The planned tasks total ${ShiftTime.duration(taskMinutes)}, which is longer than this shift (${ShiftTime.duration(durationMinutes)}). Shorten the tasks or extend the shift.';
  }

  String? get timeError => ShiftValidators.timeRange(startMinutes, endMinutes);

  int get durationMinutes => endMinutes - startMinutes;

  ShiftBuilderState copyWith({
    DateTime? date,
    int? startMinutes,
    int? endMinutes,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? coverageMessage,
    bool clearCoverage = false,
    ShiftPlan? savedPlan,
    int? taskCount,
    int? taskMinutes,
  }) {
    return ShiftBuilderState(
      date: date ?? this.date,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      coverageMessage:
          clearCoverage ? null : (coverageMessage ?? this.coverageMessage),
      savedPlan: savedPlan ?? this.savedPlan,
      taskCount: taskCount ?? this.taskCount,
      taskMinutes: taskMinutes ?? this.taskMinutes,
    );
  }

  @override
  List<Object?> get props => [
        date,
        startMinutes,
        endMinutes,
        isSaving,
        errorMessage,
        coverageMessage,
        savedPlan,
        taskCount,
        taskMinutes,
      ];
}
