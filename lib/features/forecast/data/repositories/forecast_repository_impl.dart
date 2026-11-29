import 'package:sqflite/sqflite.dart';

import '../../../../core/errors/failures.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/forecast_snapshot.dart';
import '../../domain/entities/hourly_forecast.dart';
import '../../domain/entities/weather_source.dart';
import '../../domain/repositories/forecast_repository.dart';
import '../datasources/forecast_local_data_source.dart';
import '../datasources/forecast_remote_data_source.dart';
import '../open_meteo_forecast_parser.dart';

class ForecastRepositoryImpl implements ForecastRepository {
  ForecastRepositoryImpl({
    required ForecastLocalDataSource local,
    required ForecastRemoteDataSource remote,
    DateTime Function()? clock,
  })  : _local = local,
        _remote = remote,
        _clock = clock ?? DateTime.now;

  final ForecastLocalDataSource _local;
  final ForecastRemoteDataSource _remote;
  final DateTime Function() _clock;

  @override
  Future<ForecastSnapshot?> getCached({
    required String userId,
    required String siteId,
    required WeatherSource source,
  }) {
    return _guardLocal(
      () => _local.get(userId: userId, siteId: siteId, source: source),
    );
  }

  @override
  Future<ForecastSnapshot> refreshFromApi(Site site) async {
    final json = await _remote.fetchHourly(
      latitude: site.latitude,
      longitude: site.longitude,
    );
    final hours = OpenMeteoForecastParser.parse(json);
    if (hours.isEmpty) {
      throw const ServerFailure('The weather service returned no forecast hours.');
    }
    final snapshot = ForecastSnapshot(
      siteId: site.id,
      source: WeatherSource.openMeteo,
      fetchedAt: _clock(),
      hours: hours,
    );
    await _guardLocal(
      () => _local.upsert(userId: site.userId, snapshot: snapshot),
    );
    return snapshot;
  }

  @override
  Future<ForecastSnapshot> saveManualHours({
    required Site site,
    required List<HourlyForecast> hours,
  }) async {
    if (hours.isEmpty) {
      throw const ValidationFailure('Add at least one block of weather values.');
    }
    final existing = await getCached(
      userId: site.userId,
      siteId: site.id,
      source: WeatherSource.manual,
    );
    final merged = <DateTime, HourlyForecast>{
      for (final hour in existing?.hours ?? const <HourlyForecast>[])
        hour.time: hour,
      for (final hour in hours) hour.time: hour,
    };
    final sorted = merged.values.toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    final snapshot = ForecastSnapshot(
      siteId: site.id,
      source: WeatherSource.manual,
      fetchedAt: _clock(),
      hours: sorted,
    );
    await _guardLocal(
      () => _local.upsert(userId: site.userId, snapshot: snapshot),
    );
    return snapshot;
  }

  @override
  Future<void> clearManual(Site site) {
    return _guardLocal(
      () => _local.delete(
        userId: site.userId,
        siteId: site.id,
        source: WeatherSource.manual,
      ),
    );
  }

  Future<T> _guardLocal<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException {
      throw const DatabaseFailure();
    }
  }
}
