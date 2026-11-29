import 'dart:math' as math;

import '../../../alert_settings/domain/entities/alert_profile.dart';
import '../../../alert_settings/domain/entities/break_rules.dart';
import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../task_planner/domain/entities/effort_level.dart';
import '../../../task_planner/domain/entities/plan_task.dart';
import '../entities/hour_risk.dart';
import '../entities/plan_issue.dart';
import '../entities/plan_prompt.dart';
import '../entities/plan_schedule.dart';
import '../entities/risk_level.dart';
import '../entities/schedule_block.dart';
import '../validators/break_plan_validators.dart';
import 'risk_classifier.dart';

abstract final class BreakPlanEngine {
  static const int workWindowMinutes = 60;

  static PlanSchedule build({
    required ShiftPlan plan,
    required List<PlanTask> tasks,
    required AlertProfile profile,
    ForecastSnapshot? snapshot,
  }) {
    final risks = _riskByHour(snapshot, plan.date, profile);
    final blocks = tasks.isEmpty
        ? <ScheduleBlock>[]
        : _generate(plan, tasks, profile, risks);
    return analyze(
      plan: plan,
      tasks: tasks,
      profile: profile,
      snapshot: snapshot,
      blocks: blocks,
    );
  }

  static PlanSchedule analyze({
    required ShiftPlan plan,
    required List<PlanTask> tasks,
    required AlertProfile profile,
    required ForecastSnapshot? snapshot,
    required List<ScheduleBlock> blocks,
  }) {
    final risks = _riskByHour(snapshot, plan.date, profile);
    final rated = [
      for (final block in blocks)
        block.copyWith(
          risk: _riskOver(risks, block.startMinutes, block.endMinutes),
        ),
    ];
    final shiftHours = _shiftHourRisks(risks, plan);
    return PlanSchedule(
      blocks: rated,
      shiftStartMinutes: plan.startMinutes,
      shiftEndMinutes: plan.endMinutes,
      hourRisks: shiftHours,
      issues: _issues(
        plan: plan,
        tasks: tasks,
        blocks: rated,
        risks: risks,
        shiftHours: shiftHours,
        hasSnapshot: snapshot != null,
      ),
      prompts: _prompts(plan, profile, shiftHours),
    );
  }

  static List<ScheduleBlock>? setBreakMinutes(
    List<ScheduleBlock> blocks,
    int index,
    int minutes,
  ) {
    if (index < 0 || index >= blocks.length) return null;
    final target = blocks[index];
    if (!target.isRest) return null;
    if (BreakPlanValidators.breakMinutesValue(minutes) != null) return null;
    final delta = minutes - target.durationMinutes;
    final suggested = target.suggestedMinutes ?? target.durationMinutes;
    final result = <ScheduleBlock>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (i < index) {
        result.add(block);
      } else if (i == index) {
        result.add(
          block.copyWith(
            endMinutes: block.startMinutes + minutes,
            isEdited: minutes != suggested,
          ),
        );
      } else {
        result.add(
          block.copyWith(
            startMinutes: block.startMinutes + delta,
            endMinutes: block.endMinutes + delta,
          ),
        );
      }
    }
    return result;
  }

  static bool matchesTasks({
    required ShiftPlan plan,
    required List<PlanTask> tasks,
    required List<ScheduleBlock> blocks,
  }) {
    if (blocks.isEmpty || tasks.isEmpty) return false;
    if (blocks.first.startMinutes != plan.startMinutes) return false;
    final worked = <String, int>{};
    final order = <String>[];
    for (final block in blocks.where((block) => block.isWork)) {
      final id = block.taskId;
      if (id == null) return false;
      if (!worked.containsKey(id)) order.add(id);
      worked[id] = (worked[id] ?? 0) + block.durationMinutes;
    }
    if (order.length != tasks.length) return false;
    for (var i = 0; i < tasks.length; i++) {
      final task = tasks[i];
      if (order[i] != task.id) return false;
      if (worked[task.id] != task.durationMinutes) return false;
    }
    final byId = {for (final task in tasks) task.id: task};
    for (final block in blocks.where((block) => block.isWork)) {
      final task = byId[block.taskId];
      if (task == null) return false;
      if (block.taskName != task.name || block.effort != task.effort) return false;
    }
    return true;
  }

  static List<ScheduleBlock> _generate(
    ShiftPlan plan,
    List<PlanTask> tasks,
    AlertProfile profile,
    Map<int, HourRisk> risks,
  ) {
    final rules = profile.breakRules;
    final blocks = <ScheduleBlock>[];
    var clock = plan.startMinutes;
    var windowWork = 0;
    var baseOwed = 0.0;
    var extraOwed = 0.0;
    final windowEffort = <EffortLevel, int>{};

    for (var index = 0; index < tasks.length; index++) {
      final task = tasks[index];
      var remaining = task.durationMinutes;
      while (remaining > 0) {
        final untilHourEnd = (clock ~/ 60 + 1) * 60 - clock;
        final chunk = math.min(
          remaining,
          math.min(workWindowMinutes - windowWork, untilHourEnd),
        );
        final level = _riskOver(risks, clock, clock + chunk);
        final hourLevel = risks[clock ~/ 60]?.level ?? RiskLevel.normal;
        baseOwed += chunk * rules.baseFor(task.effort) / 60;
        extraOwed += chunk * _extraFor(hourLevel, rules) / 60;
        windowEffort[task.effort] = (windowEffort[task.effort] ?? 0) + chunk;
        _appendWork(blocks, task, clock, clock + chunk, level);
        clock += chunk;
        remaining -= chunk;
        windowWork += chunk;

        if (windowWork == workWindowMinutes) {
          final moreWork = remaining > 0 || index < tasks.length - 1;
          final minutes = (baseOwed + extraOwed).round();
          if (moreWork && minutes > 0) {
            blocks.add(
              ScheduleBlock(
                type: BlockType.rest,
                startMinutes: clock,
                endMinutes: clock + minutes,
                risk: _riskOver(risks, clock, clock + minutes),
                reason: _breakReason(windowEffort, baseOwed, minutes),
                hydrationPrompt: profile.hydrationPrompt,
                suggestedMinutes: minutes,
              ),
            );
            clock += minutes;
          }
          windowWork = 0;
          baseOwed = 0;
          extraOwed = 0;
          windowEffort.clear();
        }
      }
    }
    return blocks;
  }

  static void _appendWork(
    List<ScheduleBlock> blocks,
    PlanTask task,
    int start,
    int end,
    RiskLevel level,
  ) {
    if (blocks.isNotEmpty) {
      final last = blocks.last;
      if (last.isWork && last.taskId == task.id && last.endMinutes == start) {
        blocks[blocks.length - 1] = last.copyWith(
          endMinutes: end,
          risk: RiskLevel.highest(last.risk, level),
        );
        return;
      }
    }
    blocks.add(
      ScheduleBlock(
        type: BlockType.work,
        startMinutes: start,
        endMinutes: end,
        taskId: task.id,
        taskName: task.name,
        effort: task.effort,
        risk: level,
      ),
    );
  }

  static int _extraFor(RiskLevel level, BreakRules rules) {
    switch (level) {
      case RiskLevel.normal:
        return 0;
      case RiskLevel.caution:
        return rules.cautionExtraMinutes;
      case RiskLevel.highCaution:
        return rules.highCautionExtraMinutes;
    }
  }

  static String _breakReason(
    Map<EffortLevel, int> windowEffort,
    double baseOwed,
    int minutes,
  ) {
    final parts = [
      for (final entry in windowEffort.entries)
        '${entry.key.label} ${entry.value} min',
    ].join(', ');
    final base = math.min(baseOwed.round(), minutes);
    final extra = minutes - base;
    final detail = extra > 0
        ? 'Base rest $base min plus $extra min extra for warm hours.'
        : 'Base rest $minutes min.';
    return 'Rest after $workWindowMinutes minutes of work ($parts). $detail';
  }

  static Map<int, HourRisk> _riskByHour(
    ForecastSnapshot? snapshot,
    DateTime date,
    AlertProfile profile,
  ) {
    final result = <int, HourRisk>{};
    if (snapshot == null) return result;
    for (final hour in snapshot.hours) {
      final time = hour.time;
      if (time.year == date.year && time.month == date.month && time.day == date.day) {
        result[time.hour] = RiskClassifier.classify(hour, profile);
      }
    }
    return result;
  }

  static RiskLevel _riskOver(Map<int, HourRisk> risks, int start, int end) {
    var level = RiskLevel.normal;
    final lastMinute = end > start ? end - 1 : start;
    for (var hour = start ~/ 60; hour <= lastMinute ~/ 60; hour++) {
      final risk = risks[hour];
      if (risk != null) level = RiskLevel.highest(level, risk.level);
    }
    return level;
  }

  static List<HourRisk> _shiftHourRisks(Map<int, HourRisk> risks, ShiftPlan plan) {
    final first = plan.startMinutes ~/ 60;
    final last = (plan.endMinutes - 1) ~/ 60;
    return [
      for (var hour = first; hour <= last; hour++)
        risks[hour] ??
            HourRisk(
              hour: DateTime(plan.date.year, plan.date.month, plan.date.day, hour),
              level: RiskLevel.normal,
              reasons: const [],
              hasData: false,
            ),
    ];
  }

  static List<PlanIssue> _issues({
    required ShiftPlan plan,
    required List<PlanTask> tasks,
    required List<ScheduleBlock> blocks,
    required Map<int, HourRisk> risks,
    required List<HourRisk> shiftHours,
    required bool hasSnapshot,
  }) {
    final issues = <PlanIssue>[];
    if (tasks.isEmpty) {
      issues.add(
        const PlanIssue(
          kind: IssueKind.noTasks,
          severity: IssueSeverity.error,
          message: 'This plan has no tasks. Add tasks to generate a break plan.',
        ),
      );
    } else {
      final taskMinutes = tasks.fold(0, (total, task) => total + task.durationMinutes);
      final shiftMinutes = plan.durationMinutes;
      final end = blocks.isEmpty ? plan.startMinutes : blocks.last.endMinutes;
      if (taskMinutes > shiftMinutes) {
        issues.add(
          PlanIssue(
            kind: IssueKind.doesNotFit,
            severity: IssueSeverity.error,
            message:
                'The tasks alone total ${ShiftTime.duration(taskMinutes)}, which is longer than the shift (${ShiftTime.duration(shiftMinutes)}). Shorten the tasks or extend the shift.',
          ),
        );
      } else if (end > plan.endMinutes) {
        issues.add(
          PlanIssue(
            kind: IssueKind.doesNotFit,
            severity: IssueSeverity.error,
            message:
                'The tasks and breaks need ${ShiftTime.duration(end - plan.startMinutes)}, but the shift is ${ShiftTime.duration(shiftMinutes)}. Shorten the tasks, reduce the rest rules or extend the shift.',
          ),
        );
      }
    }

    for (final task in tasks.where((task) => task.effort == EffortLevel.heavy)) {
      int? first;
      int? last;
      for (final block in blocks) {
        if (!block.isWork || block.taskId != task.id) continue;
        for (var hour = block.startMinutes ~/ 60;
            hour <= (block.endMinutes - 1) ~/ 60;
            hour++) {
          if (risks[hour]?.level != RiskLevel.highCaution) continue;
          final start = math.max(block.startMinutes, hour * 60);
          final end = math.min(block.endMinutes, (hour + 1) * 60);
          first = first == null ? start : math.min(first, start);
          last = last == null ? end : math.max(last, end);
        }
      }
      if (first != null && last != null) {
        issues.add(
          PlanIssue(
            kind: IssueKind.heavyInHighCaution,
            severity: IssueSeverity.warning,
            message:
                'Heavy task "${task.name}" runs during high caution hours (${ShiftTime.format(first)} to ${ShiftTime.format(last)}). Consider moving it to a cooler hour. ${_coolerHours(plan, shiftHours)}',
          ),
        );
      }
    }

    for (final task in tasks) {
      final window = task.window;
      if (window == null) continue;
      final start = blocks
          .where((block) => block.isWork && block.taskId == task.id)
          .map((block) => block.startMinutes)
          .fold<int?>(null, (earliest, value) => earliest == null ? value : math.min(earliest, value));
      if (start == null) continue;
      if (start < window.startMinutes || start > window.endMinutes) {
        issues.add(
          PlanIssue(
            kind: IssueKind.outsideWindow,
            severity: IssueSeverity.warning,
            message:
                'Task "${task.name}" starts at ${ShiftTime.format(start)}, outside its preferred start window between ${window.label}.',
          ),
        );
      }
    }

    final missing = shiftHours.where((risk) => !risk.hasData).length;
    if (!hasSnapshot) {
      issues.add(
        const PlanIssue(
          kind: IssueKind.missingWeather,
          severity: IssueSeverity.warning,
          message: 'No weather data is saved for this site. Rest uses the base rules only.',
        ),
      );
    } else if (missing > 0) {
      final noun = missing == 1 ? 'hour' : 'hours';
      issues.add(
        PlanIssue(
          kind: IssueKind.missingWeather,
          severity: IssueSeverity.warning,
          message:
              'No weather data covers $missing $noun of this shift. Those hours use the base rest only.',
        ),
      );
    }
    return issues;
  }

  static String _coolerHours(ShiftPlan plan, List<HourRisk> shiftHours) {
    int? firstHour;
    int? lastHour;
    for (final risk in shiftHours) {
      final isCool = risk.hasData && risk.level == RiskLevel.normal;
      if (isCool) {
        firstHour ??= risk.hour.hour;
        lastHour = risk.hour.hour;
      } else if (firstHour != null) {
        break;
      }
    }
    if (firstHour == null || lastHour == null) {
      return 'No cooler hours are forecast during this shift.';
    }
    final start = math.max(firstHour * 60, plan.startMinutes);
    final end = math.min((lastHour + 1) * 60, plan.endMinutes);
    return 'Cooler hours in this shift: ${ShiftTime.format(start)} to ${ShiftTime.format(end)}.';
  }

  static List<PlanPrompt> _prompts(
    ShiftPlan plan,
    AlertProfile profile,
    List<HourRisk> shiftHours,
  ) {
    return [
      for (final risk in shiftHours)
        if (risk.isFlagged)
          PlanPrompt(
            timeMinutes: math.max(risk.hour.hour * 60, plan.startMinutes),
            level: risk.level,
            text: profile.hydrationPrompt,
          ),
    ];
  }
}
