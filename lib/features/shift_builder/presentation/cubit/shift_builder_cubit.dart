import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../forecast/domain/repositories/forecast_repository.dart';
import '../../../task_planner/domain/repositories/task_repository.dart';
import '../../domain/entities/shift_plan.dart';
import '../../domain/forecast_coverage.dart';
import '../../domain/repositories/shift_plan_repository.dart';
import 'shift_builder_args.dart';
import 'shift_builder_state.dart';

enum ShiftSaveResult { saved, needsConfirmation, failed }

class ShiftBuilderCubit extends Cubit<ShiftBuilderState> {
  ShiftBuilderCubit({
    required ShiftPlanRepository plans,
    required ForecastRepository forecasts,
    required TaskRepository tasks,
    required ShiftBuilderArgs args,
    DateTime Function()? clock,
  })  : _plans = plans,
        _forecasts = forecasts,
        _tasks = tasks,
        _args = args,
        super(_initialState(args, clock ?? DateTime.now)) {
    unawaited(_loadSnapshot());
    unawaited(refreshTasks());
  }

  static const int defaultStartMinutes = 7 * 60;
  static const int defaultEndMinutes = 15 * 60;

  final ShiftPlanRepository _plans;
  final ForecastRepository _forecasts;
  final TaskRepository _tasks;
  final ShiftBuilderArgs _args;
  ForecastSnapshot? _snapshot;
  bool _snapshotLoaded = false;

  ShiftPlan? get editingPlan => _args.plan ?? state.savedPlan;

  static ShiftBuilderState _initialState(
    ShiftBuilderArgs args,
    DateTime Function() clock,
  ) {
    final plan = args.plan;
    if (plan != null) {
      return ShiftBuilderState(
        date: plan.date,
        startMinutes: plan.startMinutes,
        endMinutes: plan.endMinutes,
      );
    }
    final now = clock();
    return ShiftBuilderState(
      date: DateTime(now.year, now.month, now.day),
      startMinutes: defaultStartMinutes,
      endMinutes: defaultEndMinutes,
    );
  }

  void setDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    _emitWithCoverage(state.copyWith(date: day, clearError: true));
  }

  void setStart(int minutes) {
    _emitWithCoverage(state.copyWith(startMinutes: minutes, clearError: true));
  }

  void setEnd(int minutes) {
    _emitWithCoverage(state.copyWith(endMinutes: minutes, clearError: true));
  }

  Future<ShiftSaveResult> save({
    required String name,
    String? crewNote,
    bool confirmDuplicate = false,
  }) async {
    if (state.isSaving) return ShiftSaveResult.failed;
    final rangeError = state.timeError ?? state.tasksError;
    if (rangeError != null) {
      emit(state.copyWith(errorMessage: rangeError));
      return ShiftSaveResult.failed;
    }
    emit(state.copyWith(isSaving: true, clearError: true));
    final site = _args.site;
    final existing = editingPlan;
    try {
      if (!confirmDuplicate) {
        final duplicate = await _plans.hasPlanAtSameTime(
          userId: site.userId,
          siteId: site.id,
          date: state.date,
          startMinutes: state.startMinutes,
          endMinutes: state.endMinutes,
          excludePlanId: existing?.id,
        );
        if (duplicate) {
          if (!isClosed) emit(state.copyWith(isSaving: false));
          return ShiftSaveResult.needsConfirmation;
        }
      }
      final saved = existing == null
          ? await _plans.createPlan(
              userId: site.userId,
              siteId: site.id,
              name: name,
              date: state.date,
              startMinutes: state.startMinutes,
              endMinutes: state.endMinutes,
              crewNote: crewNote,
              forecastFetchedAt: _snapshot?.fetchedAt,
            )
          : await _plans.updatePlan(
              existing.copyWith(
                name: name,
                crewNote: crewNote ?? '',
                date: state.date,
                startMinutes: state.startMinutes,
                endMinutes: state.endMinutes,
                forecastFetchedAt: _snapshot?.fetchedAt,
              ),
            );
      if (isClosed) return ShiftSaveResult.saved;
      emit(state.copyWith(isSaving: false, savedPlan: saved));
      return ShiftSaveResult.saved;
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false, errorMessage: failure.message));
      }
      return ShiftSaveResult.failed;
    }
  }

  Future<void> refreshTasks() async {
    final plan = editingPlan;
    if (plan == null) return;
    try {
      final tasks = await _tasks.getTasks(userId: plan.userId, planId: plan.id);
      if (isClosed) return;
      emit(
        state.copyWith(
          taskCount: tasks.length,
          taskMinutes: tasks.fold<int>(0, (total, task) => total + task.durationMinutes),
        ),
      );
    } on Failure {
      return;
    }
  }

  Future<void> _loadSnapshot() async {
    try {
      final site = _args.site;
      final preferred = _args.preferredSource;
      final other = preferred == WeatherSource.manual
          ? WeatherSource.openMeteo
          : WeatherSource.manual;
      _snapshot = await _forecasts.getCached(
            userId: site.userId,
            siteId: site.id,
            source: preferred,
          ) ??
          await _forecasts.getCached(
            userId: site.userId,
            siteId: site.id,
            source: other,
          );
    } on Failure {
      _snapshot = null;
    }
    _snapshotLoaded = true;
    if (isClosed) return;
    _emitWithCoverage(state);
  }

  void _emitWithCoverage(ShiftBuilderState next) {
    final message = _coverageMessage(next);
    emit(
      next.copyWith(
        coverageMessage: message,
        clearCoverage: message == null,
      ),
    );
  }

  String? _coverageMessage(ShiftBuilderState value) {
    if (!_snapshotLoaded) return null;
    final snapshot = _snapshot;
    if (snapshot == null) {
      return 'No weather data is saved for this site. Go back to load a forecast or enter weather manually.';
    }
    final missing = ForecastCoverage.missingHours(
      snapshot: snapshot,
      date: value.date,
      startMinutes: value.startMinutes,
      endMinutes: value.endMinutes,
    );
    if (missing.isEmpty) return null;
    final noun = missing.length == 1 ? 'hour' : 'hours';
    return 'The saved weather data does not cover ${missing.length} $noun of this shift. Adjust the times or enter weather manually.';
  }
}
