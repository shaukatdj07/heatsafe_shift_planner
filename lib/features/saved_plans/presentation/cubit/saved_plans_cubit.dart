import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../alert_settings/domain/repositories/alert_profile_repository.dart';
import '../../../shift_builder/domain/entities/plan_status.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/domain/repositories/shift_plan_repository.dart';
import '../../../sites/domain/entities/sync_report.dart';
import '../../../sites/domain/repositories/site_repository.dart';
import '../../domain/entities/plan_filter.dart';
import 'saved_plans_state.dart';

class SavedPlansCubit extends Cubit<SavedPlansState> {
  SavedPlansCubit({
    required ShiftPlanRepository repository,
    required SiteRepository sites,
    required AlertProfileRepository profiles,
    required ConnectivityService connectivity,
    required String userId,
  })  : _repository = repository,
        _sites = sites,
        _profiles = profiles,
        _connectivity = connectivity,
        _userId = userId,
        super(const SavedPlansState()) {
    _changesSubscription =
        _repository.changes.listen((_) => unawaited(load()));
    _profileSubscription =
        _profiles.changes.listen((_) => unawaited(sync()));
    _connectivitySubscription = _connectivity.onStatusChanged.listen((online) {
      if (online) unawaited(sync());
    });
    unawaited(load());
  }

  final ShiftPlanRepository _repository;
  final SiteRepository _sites;
  final AlertProfileRepository _profiles;
  bool _initialSyncRequested = false;
  final ConnectivityService _connectivity;
  final String _userId;
  late final StreamSubscription<void> _changesSubscription;
  late final StreamSubscription<void> _profileSubscription;
  late final StreamSubscription<bool> _connectivitySubscription;

  Future<void> load() async {
    if (state.status != SavedPlansStatus.loaded) {
      emit(state.copyWith(status: SavedPlansStatus.loading, clearError: true));
    }
    try {
      final plans = await _repository.getPlans(_userId);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: SavedPlansStatus.loaded,
          plans: plans,
          clearError: true,
        ),
      );
      final hasPending = plans.any((plan) => plan.syncStatus != SyncStatus.synced);
      if (hasPending || !_initialSyncRequested) {
        _initialSyncRequested = true;
        unawaited(sync());
      }
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: SavedPlansStatus.failed,
          errorMessage: failure.message,
        ),
      );
    }
  }

  Future<void> sync() async {
    if (isClosed || state.isSyncing) return;
    if (!await _connectivity.isConnected()) return;
    if (isClosed) return;
    emit(state.copyWith(isSyncing: true));
    try {
      await _profiles.sync(_userId);
      await _sites.sync(_userId);
      final report = await _repository.sync(_userId);
      final plans = await _repository.getPlans(_userId);
      if (isClosed) return;
      emit(
        state.copyWith(
          isSyncing: false,
          status: SavedPlansStatus.loaded,
          plans: plans,
          notice: _noticeFor(report),
          syncError: report.failed > 0
              ? 'Some plans could not be synced. They stay on this device and will be retried.'
              : null,
          clearSyncError: report.failed == 0,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(isSyncing: false, syncError: failure.message));
    }
  }

  void setQuery(String value) {
    emit(state.copyWith(filter: state.filter.copyWith(query: value)));
  }

  void setSite(String? siteId) {
    emit(
      state.copyWith(
        filter: siteId == null
            ? state.filter.copyWith(clearSite: true)
            : state.filter.copyWith(siteId: siteId),
      ),
    );
  }

  void setStatus(PlanStatus? status) {
    emit(
      state.copyWith(
        filter: status == null
            ? state.filter.copyWith(clearStatus: true)
            : state.filter.copyWith(status: status),
      ),
    );
  }

  void setDateRange(DateTime? from, DateTime? to) {
    emit(
      state.copyWith(
        filter: from == null || to == null
            ? state.filter.copyWith(clearDates: true)
            : state.filter.copyWith(from: from, to: to),
      ),
    );
  }

  void clearFilters() {
    emit(state.copyWith(filter: const PlanFilter()));
  }

  Future<bool?> hasConflict(ShiftPlan plan, DateTime date) async {
    try {
      return await _repository.hasPlanAtSameTime(
        userId: _userId,
        siteId: plan.siteId,
        date: date,
        startMinutes: plan.startMinutes,
        endMinutes: plan.endMinutes,
      );
    } on Failure catch (failure) {
      _reportActionError(failure);
      return null;
    }
  }

  Future<ShiftPlan?> duplicate(ShiftPlan plan, DateTime date) async {
    try {
      final copy = await _repository.duplicatePlan(source: plan, date: date);
      _notify('Plan duplicated as ${copy.name}.');
      return copy;
    } on Failure catch (failure) {
      _reportActionError(failure);
      return null;
    }
  }

  Future<bool> delete(ShiftPlan plan) async {
    try {
      await _repository.deletePlan(userId: _userId, planId: plan.id);
      _notify('Plan deleted.');
      return true;
    } on Failure catch (failure) {
      _reportActionError(failure);
      return false;
    }
  }

  Future<ShiftPlan?> finalize(ShiftPlan plan) {
    return _changeStatus(plan, PlanStatus.finalized, 'Plan marked as final.');
  }

  Future<ShiftPlan?> reopen(ShiftPlan plan) {
    return _changeStatus(plan, PlanStatus.draft, 'Plan reopened as a draft.');
  }

  void consumeMessages() => emit(state.copyWith(clearMessages: true));

  Future<ShiftPlan?> _changeStatus(
    ShiftPlan plan,
    PlanStatus status,
    String message,
  ) async {
    try {
      final updated = await _repository.setStatus(plan: plan, status: status);
      _notify(message);
      return updated;
    } on Failure catch (failure) {
      _reportActionError(failure);
      return null;
    }
  }

  void _notify(String message) {
    if (isClosed) return;
    emit(state.copyWith(notice: message));
  }

  void _reportActionError(Failure failure) {
    if (isClosed) return;
    emit(state.copyWith(actionError: failure.message));
  }

  String? _noticeFor(SyncReport report) {
    if (report.conflicts == 0) return null;
    final noun = report.conflicts == 1 ? 'plan' : 'plans';
    return '${report.conflicts} $noun from another device were newer and replaced your edit on this device.';
  }

  @override
  Future<void> close() async {
    await _changesSubscription.cancel();
    await _profileSubscription.cancel();
    await _connectivitySubscription.cancel();
    return super.close();
  }
}
