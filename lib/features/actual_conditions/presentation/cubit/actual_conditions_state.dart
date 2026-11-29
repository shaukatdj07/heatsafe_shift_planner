import 'package:equatable/equatable.dart';

import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../domain/entities/condition_tolerance.dart';
import '../../domain/entities/hour_comparison.dart';
import 'hour_draft.dart';

enum ActualConditionsStatus { loading, ready, failed }

class ActualConditionsState extends Equatable {
  const ActualConditionsState({
    required this.plan,
    this.status = ActualConditionsStatus.loading,
    this.drafts = const [],
    this.forecast,
    this.tolerance = ConditionTolerance.defaults,
    this.result = const ComparisonResult(hours: []),
    this.isDirty = false,
    this.isSaving = false,
    this.errorMessage,
    this.notice,
  });

  final ShiftPlan plan;
  final ActualConditionsStatus status;
  final List<HourDraft> drafts;
  final ForecastSnapshot? forecast;
  final ConditionTolerance tolerance;
  final ComparisonResult result;
  final bool isDirty;
  final bool isSaving;
  final String? errorMessage;
  final String? notice;

  bool get canSave => isDirty && !isSaving;

  ActualConditionsState copyWith({
    ActualConditionsStatus? status,
    List<HourDraft>? drafts,
    ForecastSnapshot? forecast,
    bool clearForecast = false,
    ConditionTolerance? tolerance,
    ComparisonResult? result,
    bool? isDirty,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
  }) {
    return ActualConditionsState(
      plan: plan,
      status: status ?? this.status,
      drafts: drafts ?? this.drafts,
      forecast: clearForecast ? null : (forecast ?? this.forecast),
      tolerance: tolerance ?? this.tolerance,
      result: result ?? this.result,
      isDirty: isDirty ?? this.isDirty,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }

  @override
  List<Object?> get props => [
        plan,
        status,
        drafts,
        forecast,
        tolerance,
        result,
        isDirty,
        isSaving,
        errorMessage,
        notice,
      ];
}
