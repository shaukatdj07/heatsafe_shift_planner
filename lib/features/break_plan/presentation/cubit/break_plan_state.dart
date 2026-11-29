import 'package:equatable/equatable.dart';

import '../../../forecast/domain/entities/weather_source.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../domain/entities/plan_schedule.dart';

enum BreakPlanStatus { loading, ready, failed }

class BreakPlanState extends Equatable {
  const BreakPlanState({
    required this.plan,
    this.status = BreakPlanStatus.loading,
    this.schedule,
    this.weatherSource,
    this.weatherFetchedAt,
    this.isSaved = false,
    this.isSaving = false,
    this.profileChanged = false,
    this.errorMessage,
    this.notice,
  });

  final ShiftPlan plan;
  final BreakPlanStatus status;
  final PlanSchedule? schedule;
  final WeatherSource? weatherSource;
  final DateTime? weatherFetchedAt;
  final bool isSaved;
  final bool isSaving;
  final bool profileChanged;
  final String? errorMessage;
  final String? notice;

  bool get canSave {
    final current = schedule;
    return current != null && current.canBeSaved && !isSaved && !isSaving;
  }

  BreakPlanState copyWith({
    ShiftPlan? plan,
    BreakPlanStatus? status,
    PlanSchedule? schedule,
    WeatherSource? weatherSource,
    DateTime? weatherFetchedAt,
    bool clearWeather = false,
    bool? isSaved,
    bool? isSaving,
    bool? profileChanged,
    String? errorMessage,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
  }) {
    return BreakPlanState(
      plan: plan ?? this.plan,
      status: status ?? this.status,
      schedule: schedule ?? this.schedule,
      weatherSource: clearWeather ? null : (weatherSource ?? this.weatherSource),
      weatherFetchedAt:
          clearWeather ? null : (weatherFetchedAt ?? this.weatherFetchedAt),
      isSaved: isSaved ?? this.isSaved,
      isSaving: isSaving ?? this.isSaving,
      profileChanged: profileChanged ?? this.profileChanged,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }

  @override
  List<Object?> get props => [
        plan,
        status,
        schedule,
        weatherSource,
        weatherFetchedAt,
        isSaved,
        isSaving,
        profileChanged,
        errorMessage,
        notice,
      ];
}
