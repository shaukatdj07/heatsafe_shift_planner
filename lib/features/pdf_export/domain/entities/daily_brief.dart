import 'package:equatable/equatable.dart';

import '../../../alert_settings/domain/entities/alert_profile.dart';
import '../../../break_plan/domain/entities/risk_level.dart';
import '../../../break_plan/domain/entities/schedule_block.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../task_planner/domain/entities/plan_task.dart';

class BriefHour extends Equatable {
  const BriefHour({
    required this.hourMinutes,
    required this.conditionLabel,
    required this.level,
    required this.reasons,
    required this.hasData,
    this.temperature,
    this.humidity,
    this.windSpeed,
  });

  final int hourMinutes;
  final double? temperature;
  final double? humidity;
  final double? windSpeed;
  final String conditionLabel;
  final RiskLevel level;
  final List<String> reasons;
  final bool hasData;

  bool get isFlagged => hasData && level != RiskLevel.normal;

  @override
  List<Object?> get props => [
        hourMinutes,
        temperature,
        humidity,
        windSpeed,
        conditionLabel,
        level,
        reasons,
        hasData,
      ];
}

class BriefPrompt extends Equatable {
  const BriefPrompt({
    required this.timeMinutes,
    required this.text,
    required this.level,
  });

  final int timeMinutes;
  final String text;
  final RiskLevel level;

  @override
  List<Object?> get props => [timeMinutes, text, level];
}

class DailyBrief extends Equatable {
  const DailyBrief({
    required this.siteName,
    required this.planName,
    required this.date,
    required this.startMinutes,
    required this.endMinutes,
    required this.statusLabel,
    required this.weatherSource,
    required this.forecastFetchedAt,
    required this.isForecastStale,
    required this.hours,
    required this.tasks,
    required this.blocks,
    required this.prompts,
    required this.notes,
    required this.profile,
    required this.totalWorkMinutes,
    required this.totalBreakMinutes,
    required this.generatedAt,
    this.crewNote,
  });

  final String siteName;
  final String planName;
  final String? crewNote;
  final DateTime date;
  final int startMinutes;
  final int endMinutes;
  final String statusLabel;
  final WeatherSource weatherSource;
  final DateTime forecastFetchedAt;
  final bool isForecastStale;
  final List<BriefHour> hours;
  final List<PlanTask> tasks;
  final List<ScheduleBlock> blocks;
  final List<BriefPrompt> prompts;
  final List<String> notes;
  final AlertProfile profile;
  final int totalWorkMinutes;
  final int totalBreakMinutes;
  final DateTime generatedAt;

  List<BriefHour> get flaggedHours =>
      hours.where((hour) => hour.isFlagged).toList();

  bool get hasWeatherData => hours.any((hour) => hour.hasData);

  bool get requiresAttribution => weatherSource == WeatherSource.openMeteo;

  @override
  List<Object?> get props => [
        siteName,
        planName,
        crewNote,
        date,
        startMinutes,
        endMinutes,
        statusLabel,
        weatherSource,
        forecastFetchedAt,
        isForecastStale,
        hours,
        tasks,
        blocks,
        prompts,
        notes,
        profile,
        totalWorkMinutes,
        totalBreakMinutes,
        generatedAt,
      ];
}
