import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/alert_settings/domain/entities/alert_defaults.dart';
import 'package:heatsafe_shift/features/alert_settings/domain/entities/alert_profile.dart';
import 'package:heatsafe_shift/features/break_plan/domain/engine/break_plan_engine.dart';
import 'package:heatsafe_shift/features/break_plan/domain/entities/schedule_block.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/forecast_snapshot.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/hourly_forecast.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/weather_source.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/plan_status.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/shift_plan.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/effort_level.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/plan_task.dart';

ShiftPlan briefPlan({int start = 420, int end = 900}) {
  return ShiftPlan(
    id: 'plan',
    userId: 'user',
    siteId: 'site',
    name: 'Morning shift',
    date: DateTime(2026, 11, 10),
    startMinutes: start,
    endMinutes: end,
    status: PlanStatus.finalized,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
    syncStatus: SyncStatus.synced,
  );
}

PlanTask briefTask(String id, int minutes, EffortLevel effort, int order) {
  return PlanTask(
    id: id,
    userId: 'user',
    planId: 'plan',
    name: 'Task $id',
    durationMinutes: minutes,
    effort: effort,
    sortOrder: order,
    updatedAt: DateTime(2026, 11, 1),
    syncStatus: SyncStatus.synced,
  );
}

AlertProfile briefProfile() {
  return AlertProfile(
    id: 'profile',
    userId: 'user',
    policyName: AlertDefaults.policyName,
    temperatureCaution: AlertDefaults.temperatureCaution,
    temperatureHigh: AlertDefaults.temperatureHigh,
    humidityCaution: AlertDefaults.humidityCaution,
    windLimit: AlertDefaults.windLimit,
    breakRules: AlertDefaults.breakRules,
    hydrationPrompt: AlertDefaults.hydrationPrompt,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
    syncStatus: SyncStatus.synced,
  );
}

ForecastSnapshot briefSnapshot({
  WeatherSource source = WeatherSource.openMeteo,
  DateTime? fetchedAt,
  int firstHour = 7,
  int lastHour = 14,
}) {
  return ForecastSnapshot(
    siteId: 'site',
    source: source,
    fetchedAt: fetchedAt ?? DateTime(2026, 11, 10, 6),
    hours: [
      for (var hour = firstHour; hour <= lastHour; hour++)
        HourlyForecast(
          time: DateTime(2026, 11, 10, hour),
          temperature: hour == 12 ? 37 : 26 + hour * 0.5,
          humidity: 40,
          windSpeed: 8,
          weatherCode: 1,
        ),
    ],
  );
}

List<ScheduleBlock> briefBlocks(
  ShiftPlan plan,
  List<PlanTask> tasks,
  ForecastSnapshot? snapshot,
) {
  return BreakPlanEngine.build(
    plan: plan,
    tasks: tasks,
    profile: briefProfile(),
    snapshot: snapshot,
  ).blocks;
}
