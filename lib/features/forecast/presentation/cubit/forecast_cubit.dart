import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/forecast_snapshot.dart';
import '../../domain/entities/weather_source.dart';
import '../../domain/repositories/forecast_repository.dart';
import 'forecast_state.dart';

class ForecastCubit extends Cubit<ForecastState> {
  ForecastCubit({
    required ForecastRepository repository,
    required ConnectivityService connectivity,
    required Site site,
    DateTime Function()? clock,
  })  : _repository = repository,
        _connectivity = connectivity,
        _site = site,
        _clock = clock ?? DateTime.now,
        super(const ForecastState()) {
    _subscription = _connectivity.onStatusChanged.listen((online) {
      if (online && (state.isOffline || state.apiSnapshot == null)) {
        unawaited(refresh());
      }
    });
    unawaited(load());
  }

  final ForecastRepository _repository;
  final ConnectivityService _connectivity;
  final Site _site;
  final DateTime Function() _clock;
  late final StreamSubscription<bool> _subscription;

  Site get site => _site;

  Future<void> load() async {
    try {
      await _readCache();
      if (isClosed) return;
      await refresh();
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ForecastStatus.unavailable,
          errorMessage: failure.message,
        ),
      );
    }
  }

  Future<void> reloadCache({WeatherSource? prefer}) async {
    try {
      await _readCache(prefer: prefer, clearManualWhenMissing: true);
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: failure.message));
    }
  }

  Future<void> refresh() async {
    if (isClosed || state.isRefreshing) return;
    if (!await _connectivity.isConnected()) {
      if (isClosed) return;
      final offline = state.copyWith(isOffline: true, clearError: true);
      emit(offline.copyWith(status: _statusFor(offline)));
      return;
    }
    emit(state.copyWith(isRefreshing: true, isOffline: false, clearError: true));
    try {
      final snapshot = await _repository.refreshFromApi(_site);
      if (isClosed) return;
      final next = state.copyWith(
        apiSnapshot: snapshot,
        isRefreshing: false,
        isStale: false,
      );
      emit(next.copyWith(status: _statusFor(next)));
    } on Failure catch (failure) {
      if (isClosed) return;
      final next = state.copyWith(
        isRefreshing: false,
        errorMessage: failure.message,
      );
      emit(next.copyWith(status: _statusFor(next)));
    }
  }

  void selectSource(WeatherSource source) {
    final snapshot = source == WeatherSource.manual
        ? state.manualSnapshot
        : state.apiSnapshot;
    if (snapshot == null) return;
    emit(state.copyWith(activeSource: source));
  }

  Future<void> clearManual() async {
    try {
      await _repository.clearManual(_site);
      if (isClosed) return;
      final next = state.copyWith(
        clearManualSnapshot: true,
        activeSource: WeatherSource.openMeteo,
      );
      emit(next.copyWith(status: _statusFor(next)));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: failure.message));
    }
  }

  Future<void> _readCache({
    WeatherSource? prefer,
    bool clearManualWhenMissing = false,
  }) async {
    final api = await _repository.getCached(
      userId: _site.userId,
      siteId: _site.id,
      source: WeatherSource.openMeteo,
    );
    final manual = await _repository.getCached(
      userId: _site.userId,
      siteId: _site.id,
      source: WeatherSource.manual,
    );
    if (isClosed) return;
    final active = _resolveActive(api, manual, prefer ?? state.activeSource);
    final next = state.copyWith(
      apiSnapshot: api,
      manualSnapshot: manual,
      clearManualSnapshot: clearManualWhenMissing && manual == null,
      activeSource: active,
      isStale: api != null && api.isStale(_clock()),
    );
    emit(next.copyWith(status: _statusFor(next)));
  }

  WeatherSource _resolveActive(
    ForecastSnapshot? api,
    ForecastSnapshot? manual,
    WeatherSource wanted,
  ) {
    if (wanted == WeatherSource.manual && manual != null) {
      return WeatherSource.manual;
    }
    if (wanted == WeatherSource.openMeteo && api != null) {
      return WeatherSource.openMeteo;
    }
    if (api != null) return WeatherSource.openMeteo;
    if (manual != null) return WeatherSource.manual;
    return WeatherSource.openMeteo;
  }

  ForecastStatus _statusFor(ForecastState value) {
    final hasData = value.apiSnapshot != null || value.manualSnapshot != null;
    if (hasData) return ForecastStatus.ready;
    return value.isRefreshing ? ForecastStatus.loading : ForecastStatus.unavailable;
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
