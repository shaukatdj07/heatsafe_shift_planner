import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/sync_report.dart';
import '../../domain/repositories/site_repository.dart';
import 'site_state.dart';

class SiteCubit extends Cubit<SiteState> {
  SiteCubit({
    required SiteRepository repository,
    required ConnectivityService connectivity,
    required String userId,
  })  : _repository = repository,
        _connectivity = connectivity,
        _userId = userId,
        super(const SiteState()) {
    _connectivitySubscription = _connectivity.onStatusChanged.listen((online) {
      if (online) unawaited(sync());
    });
    unawaited(load());
  }

  final SiteRepository _repository;
  final ConnectivityService _connectivity;
  final String _userId;
  late final StreamSubscription<bool> _connectivitySubscription;

  Future<void> load() async {
    emit(state.copyWith(status: SiteLoadStatus.loading, clearError: true));
    try {
      final sites = await _repository.getSites(_userId);
      if (isClosed) return;
      emit(state.copyWith(status: SiteLoadStatus.loaded, sites: sites));
      unawaited(sync());
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: SiteLoadStatus.failed,
          errorMessage: failure.message,
        ),
      );
    }
  }

  Future<Site?> createSite({
    required String name,
    required double latitude,
    required double longitude,
    String? timezone,
  }) {
    return _save(
      () => _repository.createSite(
        userId: _userId,
        name: name,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
      ),
    );
  }

  Future<Site?> updateSite(Site site) => _save(() => _repository.updateSite(site));

  Future<void> deleteSite(String siteId) async {
    try {
      await _repository.deleteSite(userId: _userId, siteId: siteId);
      final sites = await _repository.getSites(_userId);
      if (isClosed) return;
      emit(
        state.copyWith(
          sites: sites,
          notice: 'Site deleted.',
          clearError: true,
        ),
      );
      unawaited(sync());
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: failure.message));
    }
  }

  Future<void> sync() async {
    if (isClosed || state.isSyncing) return;
    if (!await _connectivity.isConnected()) return;
    if (isClosed) return;
    emit(state.copyWith(isSyncing: true));
    try {
      final report = await _repository.sync(_userId);
      final sites = await _repository.getSites(_userId);
      if (isClosed) return;
      emit(
        state.copyWith(
          isSyncing: false,
          status: SiteLoadStatus.loaded,
          sites: sites,
          notice: _noticeFor(report),
          errorMessage: report.failed > 0
              ? 'Some changes could not be synced. They stay on this device and will be retried.'
              : null,
          clearError: report.failed == 0,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(isSyncing: false, errorMessage: failure.message));
    }
  }

  void clearSaveError() => emit(state.copyWith(clearSaveError: true));

  void consumeNotice() => emit(state.copyWith(clearNotice: true));

  Future<Site?> _save(Future<Site> Function() action) async {
    if (state.isSaving) return null;
    emit(state.copyWith(isSaving: true, clearSaveError: true));
    try {
      final saved = await action();
      final sites = await _repository.getSites(_userId);
      if (isClosed) return saved;
      emit(
        state.copyWith(
          isSaving: false,
          status: SiteLoadStatus.loaded,
          sites: sites,
          notice: 'Site saved.',
        ),
      );
      unawaited(sync());
      return saved;
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false, saveError: failure.message));
      }
      return null;
    }
  }

  String? _noticeFor(SyncReport report) {
    if (report.conflicts == 0) return null;
    final noun = report.conflicts == 1 ? 'change' : 'changes';
    return '${report.conflicts} site $noun from another device were newer and replaced your edit on this device.';
  }

  @override
  Future<void> close() async {
    await _connectivitySubscription.cancel();
    return super.close();
  }
}
