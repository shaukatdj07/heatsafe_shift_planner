import 'package:equatable/equatable.dart';

import 'hour_risk.dart';
import 'plan_issue.dart';
import 'plan_prompt.dart';
import 'schedule_block.dart';

class PlanSchedule extends Equatable {
  const PlanSchedule({
    required this.blocks,
    required this.shiftStartMinutes,
    required this.shiftEndMinutes,
    required this.hourRisks,
    required this.issues,
    required this.prompts,
  });

  final List<ScheduleBlock> blocks;
  final int shiftStartMinutes;
  final int shiftEndMinutes;
  final List<HourRisk> hourRisks;
  final List<PlanIssue> issues;
  final List<PlanPrompt> prompts;

  int get totalWorkMinutes => blocks
      .where((block) => block.isWork)
      .fold(0, (total, block) => total + block.durationMinutes);

  int get totalBreakMinutes => blocks
      .where((block) => block.isRest)
      .fold(0, (total, block) => total + block.durationMinutes);

  int get endMinutes => blocks.isEmpty ? shiftStartMinutes : blocks.last.endMinutes;

  int get shiftMinutes => shiftEndMinutes - shiftStartMinutes;

  int get overflowMinutes => endMinutes > shiftEndMinutes ? endMinutes - shiftEndMinutes : 0;

  bool get fits => overflowMinutes == 0;

  bool get hasErrors => issues.any((issue) => issue.isError);

  bool get canBeSaved => blocks.isNotEmpty && !hasErrors;

  List<HourRisk> get flaggedHours =>
      hourRisks.where((risk) => risk.isFlagged).toList();

  @override
  List<Object?> get props => [
        blocks,
        shiftStartMinutes,
        shiftEndMinutes,
        hourRisks,
        issues,
        prompts,
      ];
}
