import '../../../core/errors/failures.dart';
import '../../alert_settings/domain/entities/alert_profile.dart';
import '../../break_plan/domain/engine/break_plan_engine.dart';
import '../../break_plan/domain/entities/plan_prompt.dart';
import '../../break_plan/domain/entities/risk_level.dart';
import '../../break_plan/domain/entities/schedule_block.dart';
import '../../forecast/domain/entities/forecast_snapshot.dart';
import '../../forecast/domain/entities/hourly_forecast.dart';
import '../../forecast/domain/entities/weather_condition.dart';
import '../../shift_builder/domain/entities/shift_plan.dart';
import '../../task_planner/domain/entities/plan_task.dart';
import 'entities/daily_brief.dart';

abstract final class DailyBriefBuilder {
  static DailyBrief build({
    required ShiftPlan plan,
    required String? siteName,
    required List<PlanTask> tasks,
    required List<ScheduleBlock> blocks,
    required AlertProfile profile,
    required ForecastSnapshot? snapshot,
    required DateTime now,
  }) {
    if (blocks.isEmpty) {
      throw const ValidationFailure(
        'Save a break plan before exporting the brief.',
      );
    }
    if (!BreakPlanEngine.matchesTasks(plan: plan, tasks: tasks, blocks: blocks)) {
      throw const ValidationFailure(
        'Tasks or shift times changed after the break plan was saved. Open the break plan and save it again.',
      );
    }
    if (snapshot == null) {
      throw const ValidationFailure(
        'Fetch a forecast or enter weather manually first. The brief must show the weather source and its time.',
      );
    }

    final schedule = BreakPlanEngine.analyze(
      plan: plan,
      tasks: tasks,
      profile: profile,
      snapshot: snapshot,
      blocks: blocks,
    );
    final forecastByHour = <int, HourlyForecast>{};
    for (final hour in snapshot.hours) {
      if (_sameDay(hour.time, plan.date)) {
        forecastByHour[hour.time.hour] = hour;
      }
    }

    return DailyBrief(
      siteName: _clean(siteName) ?? 'Unknown site',
      planName: plan.name,
      crewNote: _clean(plan.crewNote),
      date: plan.date,
      startMinutes: plan.startMinutes,
      endMinutes: plan.endMinutes,
      statusLabel: plan.status.label,
      weatherSource: snapshot.source,
      forecastFetchedAt: snapshot.fetchedAt,
      isForecastStale: snapshot.isStale(now),
      hours: [
        for (final risk in schedule.hourRisks)
          BriefHour(
            hourMinutes: risk.hour.hour * 60,
            temperature: forecastByHour[risk.hour.hour]?.temperature,
            humidity: forecastByHour[risk.hour.hour]?.humidity,
            windSpeed: forecastByHour[risk.hour.hour]?.windSpeed,
            conditionLabel: WeatherCondition.describe(
              forecastByHour[risk.hour.hour]?.weatherCode,
            ),
            level: risk.level,
            reasons: risk.reasons,
            hasData: risk.hasData,
          ),
      ],
      tasks: tasks,
      blocks: schedule.blocks,
      prompts: _prompts(schedule.prompts, schedule.blocks),
      notes: [for (final issue in schedule.issues) issue.message],
      profile: profile,
      totalWorkMinutes: schedule.totalWorkMinutes,
      totalBreakMinutes: schedule.totalBreakMinutes,
      generatedAt: now,
    );
  }

  static List<BriefPrompt> _prompts(
    List<PlanPrompt> hourPrompts,
    List<ScheduleBlock> blocks,
  ) {
    final seen = <String>{};
    final prompts = <BriefPrompt>[];
    void add(int time, String? text, RiskLevel level) {
      final clean = _clean(text);
      if (clean == null) return;
      if (!seen.add('$time|$clean')) return;
      prompts.add(BriefPrompt(timeMinutes: time, text: clean, level: level));
    }

    for (final prompt in hourPrompts) {
      add(prompt.timeMinutes, prompt.text, prompt.level);
    }
    for (final block in blocks) {
      if (block.isRest) add(block.startMinutes, block.hydrationPrompt, block.risk);
    }
    prompts.sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    return prompts;
  }

  static String? _clean(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
