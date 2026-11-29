import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../forecast/domain/repositories/forecast_repository.dart';
import '../../../shift_builder/domain/repositories/shift_plan_repository.dart';
import '../../domain/engine/forecast_actual_engine.dart';
import '../../domain/entities/actual_input.dart';
import '../../domain/entities/condition_tolerance.dart';
import '../../domain/entities/hour_comparison.dart';
import '../../domain/repositories/actual_condition_repository.dart';
import '../../domain/repositories/tolerance_repository.dart';
import 'actual_conditions_args.dart';
import 'actual_conditions_state.dart';
import 'hour_draft.dart';

class ActualConditionsCubit extends Cubit<ActualConditionsState> {
  ActualConditionsCubit({
    required ActualConditionRepository readings,
    required ForecastRepository forecasts,
    required ToleranceRepository tolerances,
    required ShiftPlanRepository plans,
    required ActualConditionsArgs args,
  })  : _readings = readings,
        _forecasts = forecasts,
        _tolerances = tolerances,
        _plans = plans,
        _args = args,
        super(ActualConditionsState(plan: args.plan)) {
    unawaited(load());
  }

  final ActualConditionRepository _readings;
  final ForecastRepository _forecasts;
  final ToleranceRepository _tolerances;
  final ShiftPlanRepository _plans;
  final ActualConditionsArgs _args;

  List<HourDraft> _baseline = const [];

  String? get siteName => _args.siteName;

  Future<void> load() async {
    emit(ActualConditionsState(plan: state.plan));
    try {
      final plan = state.plan;
      final saved = await _readings.getReadings(
        userId: plan.userId,
        planId: plan.id,
      );
      final tolerance = await _tolerances.getTolerance(plan.userId);
      final forecast = await _loadForecast();
      if (isClosed) return;
      final byHour = {for (final reading in saved) reading.hourMinutes: reading.input};
      final drafts = [
        for (final hour in ForecastActualEngine.shiftHours(plan))
          _draftFor(hour, byHour[hour]),
      ];
      _baseline = drafts;
      emit(
        ActualConditionsState(
          plan: plan,
          status: ActualConditionsStatus.ready,
          drafts: drafts,
          forecast: forecast,
          tolerance: tolerance,
          result: _compare(drafts, forecast, tolerance),
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ActualConditionsStatus.failed,
          errorMessage: failure.message,
        ),
      );
    }
  }

  void setValue(int hourMinutes, ActualField field, String value) {
    final drafts = [
      for (final draft in state.drafts)
        draft.hourMinutes == hourMinutes ? draft.withField(field, value) : draft,
    ];
    emit(
      state.copyWith(
        drafts: drafts,
        result: _compare(drafts, state.forecast, state.tolerance),
        isDirty: !_sameDrafts(drafts, _baseline),
        clearError: true,
      ),
    );
  }

  Future<void> updateTolerance(ConditionTolerance tolerance) async {
    try {
      await _tolerances.saveTolerance(state.plan.userId, tolerance);
      if (isClosed) return;
      emit(
        state.copyWith(
          tolerance: tolerance,
          result: _compare(state.drafts, state.forecast, tolerance),
          notice: 'Tolerance updated.',
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: 'The tolerance could not be saved.'));
    }
  }

  Future<bool> save() async {
    if (!state.canSave) return false;
    if (state.drafts.any((draft) => !draft.isValid)) {
      emit(state.copyWith(errorMessage: 'Fix the highlighted values before saving.'));
      return false;
    }
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _readings.saveReadings(
        plan: state.plan,
        inputs: [for (final draft in state.drafts) draft.toInput()],
      );
      _plans.notifyChanged();
      if (isClosed) return true;
      _baseline = state.drafts;
      emit(
        state.copyWith(
          isSaving: false,
          isDirty: false,
          notice: 'Actual conditions saved.',
        ),
      );
      return true;
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false, errorMessage: failure.message));
      }
      return false;
    }
  }

  void consumeNotice() => emit(state.copyWith(clearNotice: true));

  Future<ForecastSnapshot?> _loadForecast() async {
    final plan = state.plan;
    try {
      return await _forecasts.getCached(
            userId: plan.userId,
            siteId: plan.siteId,
            source: WeatherSource.openMeteo,
          ) ??
          await _forecasts.getCached(
            userId: plan.userId,
            siteId: plan.siteId,
            source: WeatherSource.manual,
          );
    } on Failure {
      return null;
    }
  }

  HourDraft _draftFor(int hourMinutes, ActualInput? input) {
    if (input == null) return HourDraft(hourMinutes: hourMinutes);
    return HourDraft(
      hourMinutes: hourMinutes,
      temperature: _text(input.temperature),
      humidity: _text(input.humidity),
      wind: _text(input.wind),
    );
  }

  String _text(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble() ? value.toInt().toString() : value.toString();
  }

  ComparisonResult _compare(
    List<HourDraft> drafts,
    ForecastSnapshot? forecast,
    ConditionTolerance tolerance,
  ) {
    return ForecastActualEngine.compare(
      plan: state.plan,
      forecast: forecast,
      actuals: {
        for (final draft in drafts) draft.hourMinutes: draft.toInput(),
      },
      tolerance: tolerance,
    );
  }

  bool _sameDrafts(List<HourDraft> a, List<HourDraft> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
