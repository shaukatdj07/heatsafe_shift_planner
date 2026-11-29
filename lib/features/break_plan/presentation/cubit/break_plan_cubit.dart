import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../alert_settings/domain/entities/alert_profile.dart';
import '../../../alert_settings/domain/repositories/alert_profile_repository.dart';
import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../forecast/domain/repositories/forecast_repository.dart';
import '../../../shift_builder/domain/repositories/shift_plan_repository.dart';
import '../../../task_planner/domain/entities/plan_task.dart';
import '../../../task_planner/domain/repositories/task_repository.dart';
import '../../domain/engine/break_plan_engine.dart';
import '../../domain/repositories/time_block_repository.dart';
import '../../domain/validators/break_plan_validators.dart';
import 'break_plan_args.dart';
import 'break_plan_state.dart';

class BreakPlanCubit extends Cubit<BreakPlanState> {
  BreakPlanCubit({
    required ShiftPlanRepository plans,
    required TaskRepository tasks,
    required AlertProfileRepository profiles,
    required ForecastRepository forecasts,
    required TimeBlockRepository blocks,
    required BreakPlanArgs args,
  })  : _plans = plans,
        _tasks = tasks,
        _profiles = profiles,
        _forecasts = forecasts,
        _blocks = blocks,
        _args = args,
        super(BreakPlanState(plan: args.plan)) {
    _subscription = _profiles.changes.listen((_) {
      if (state.status == BreakPlanStatus.ready) {
        emit(state.copyWith(profileChanged: true));
      }
    });
    unawaited(load());
  }

  final ShiftPlanRepository _plans;
  final TaskRepository _tasks;
  final AlertProfileRepository _profiles;
  final ForecastRepository _forecasts;
  final TimeBlockRepository _blocks;
  final BreakPlanArgs _args;
  late final StreamSubscription<void> _subscription;

  List<PlanTask> _taskList = const [];
  AlertProfile? _profile;
  ForecastSnapshot? _snapshot;

  String? get siteName => _args.siteName;

  Future<void> load() async {
    if (state.status != BreakPlanStatus.ready) {
      emit(BreakPlanState(plan: state.plan));
    }
    try {
      await _readInputs();
      final saved = await _blocks.getBlocks(
        userId: state.plan.userId,
        planId: state.plan.id,
      );
      if (isClosed) return;
      final profile = _profile!;
      final useSaved = BreakPlanEngine.matchesTasks(
        plan: state.plan,
        tasks: _taskList,
        blocks: saved,
      );
      final schedule = useSaved
          ? BreakPlanEngine.analyze(
              plan: state.plan,
              tasks: _taskList,
              profile: profile,
              snapshot: _snapshot,
              blocks: saved,
            )
          : BreakPlanEngine.build(
              plan: state.plan,
              tasks: _taskList,
              profile: profile,
              snapshot: _snapshot,
            );
      emit(
        _withWeather(
          state.copyWith(
            status: BreakPlanStatus.ready,
            schedule: schedule,
            isSaved: useSaved,
            profileChanged: false,
            clearError: true,
            notice: saved.isNotEmpty && !useSaved
                ? 'Tasks or shift times changed since the last save, so the plan was regenerated.'
                : null,
          ),
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: BreakPlanStatus.failed,
          errorMessage: failure.message,
        ),
      );
    }
  }

  Future<void> regenerate() async {
    try {
      await _readInputs();
      if (isClosed) return;
      final schedule = BreakPlanEngine.build(
        plan: state.plan,
        tasks: _taskList,
        profile: _profile!,
        snapshot: _snapshot,
      );
      emit(
        _withWeather(
          state.copyWith(
            status: BreakPlanStatus.ready,
            schedule: schedule,
            isSaved: false,
            profileChanged: false,
            clearError: true,
            notice: 'Plan regenerated.',
          ),
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: failure.message));
    }
  }

  bool editBreak(int index, int minutes) {
    final current = state.schedule;
    final profile = _profile;
    if (current == null || profile == null) return false;
    final updated = BreakPlanEngine.setBreakMinutes(current.blocks, index, minutes);
    if (updated == null) {
      emit(
        state.copyWith(
          errorMessage: BreakPlanValidators.breakMinutesValue(minutes) ??
              'This break cannot be edited.',
        ),
      );
      return false;
    }
    emit(
      state.copyWith(
        schedule: BreakPlanEngine.analyze(
          plan: state.plan,
          tasks: _taskList,
          profile: profile,
          snapshot: _snapshot,
          blocks: updated,
        ),
        isSaved: false,
        clearError: true,
      ),
    );
    return true;
  }

  Future<bool> save() async {
    final current = state.schedule;
    final profile = _profile;
    if (current == null || profile == null || !state.canSave) return false;
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _blocks.replaceBlocks(plan: state.plan, blocks: current.blocks);
      final updatedPlan = await _plans.updatePlan(
        state.plan.copyWith(
          profileId: profile.id,
          forecastFetchedAt: _snapshot?.fetchedAt,
        ),
      );
      if (isClosed) return true;
      emit(
        state.copyWith(
          plan: updatedPlan,
          isSaving: false,
          isSaved: true,
          notice: 'Break plan saved.',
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

  void clearError() => emit(state.copyWith(clearError: true));

  Future<void> _readInputs() async {
    final plan = state.plan;
    _taskList = await _tasks.getTasks(userId: plan.userId, planId: plan.id);
    _profile = await _profiles.getActiveProfile(plan.userId);
    final preferred = _args.preferredSource;
    final other = preferred == WeatherSource.manual
        ? WeatherSource.openMeteo
        : WeatherSource.manual;
    try {
      _snapshot = await _forecasts.getCached(
            userId: plan.userId,
            siteId: plan.siteId,
            source: preferred,
          ) ??
          await _forecasts.getCached(
            userId: plan.userId,
            siteId: plan.siteId,
            source: other,
          );
    } on Failure {
      _snapshot = null;
    }
  }

  BreakPlanState _withWeather(BreakPlanState value) {
    final snapshot = _snapshot;
    if (snapshot == null) return value.copyWith(clearWeather: true);
    return value.copyWith(
      weatherSource: snapshot.source,
      weatherFetchedAt: snapshot.fetchedAt,
    );
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
