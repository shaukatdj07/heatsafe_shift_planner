import 'package:equatable/equatable.dart';

import '../../../task_planner/domain/entities/effort_level.dart';
import 'risk_level.dart';

enum BlockType { work, rest }

class ScheduleBlock extends Equatable {
  const ScheduleBlock({
    required this.type,
    required this.startMinutes,
    required this.endMinutes,
    this.taskId,
    this.taskName,
    this.effort,
    this.risk = RiskLevel.normal,
    this.reason,
    this.hydrationPrompt,
    this.suggestedMinutes,
    this.isEdited = false,
  });

  final BlockType type;
  final int startMinutes;
  final int endMinutes;
  final String? taskId;
  final String? taskName;
  final EffortLevel? effort;
  final RiskLevel risk;
  final String? reason;
  final String? hydrationPrompt;
  final int? suggestedMinutes;
  final bool isEdited;

  int get durationMinutes => endMinutes - startMinutes;

  bool get isWork => type == BlockType.work;

  bool get isRest => type == BlockType.rest;

  ScheduleBlock copyWith({
    int? startMinutes,
    int? endMinutes,
    RiskLevel? risk,
    bool? isEdited,
  }) {
    return ScheduleBlock(
      type: type,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      taskId: taskId,
      taskName: taskName,
      effort: effort,
      risk: risk ?? this.risk,
      reason: reason,
      hydrationPrompt: hydrationPrompt,
      suggestedMinutes: suggestedMinutes,
      isEdited: isEdited ?? this.isEdited,
    );
  }

  @override
  List<Object?> get props => [
        type,
        startMinutes,
        endMinutes,
        taskId,
        taskName,
        effort,
        risk,
        reason,
        hydrationPrompt,
        suggestedMinutes,
        isEdited,
      ];
}
