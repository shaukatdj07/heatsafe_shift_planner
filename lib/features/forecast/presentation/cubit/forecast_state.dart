import 'package:equatable/equatable.dart';

import '../../domain/entities/forecast_snapshot.dart';
import '../../domain/entities/weather_source.dart';

enum ForecastStatus { loading, ready, unavailable }

class ForecastState extends Equatable {
  const ForecastState({
    this.status = ForecastStatus.loading,
    this.apiSnapshot,
    this.manualSnapshot,
    this.activeSource = WeatherSource.openMeteo,
    this.isRefreshing = false,
    this.isOffline = false,
    this.isStale = false,
    this.errorMessage,
  });

  final ForecastStatus status;
  final ForecastSnapshot? apiSnapshot;
  final ForecastSnapshot? manualSnapshot;
  final WeatherSource activeSource;
  final bool isRefreshing;
  final bool isOffline;
  final bool isStale;
  final String? errorMessage;

  ForecastSnapshot? get activeSnapshot =>
      activeSource == WeatherSource.manual ? manualSnapshot : apiSnapshot;

  bool get hasBothSources => apiSnapshot != null && manualSnapshot != null;

  ForecastState copyWith({
    ForecastStatus? status,
    ForecastSnapshot? apiSnapshot,
    ForecastSnapshot? manualSnapshot,
    bool clearManualSnapshot = false,
    WeatherSource? activeSource,
    bool? isRefreshing,
    bool? isOffline,
    bool? isStale,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ForecastState(
      status: status ?? this.status,
      apiSnapshot: apiSnapshot ?? this.apiSnapshot,
      manualSnapshot:
          clearManualSnapshot ? null : (manualSnapshot ?? this.manualSnapshot),
      activeSource: activeSource ?? this.activeSource,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isOffline: isOffline ?? this.isOffline,
      isStale: isStale ?? this.isStale,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        apiSnapshot,
        manualSnapshot,
        activeSource,
        isRefreshing,
        isOffline,
        isStale,
        errorMessage,
      ];
}
