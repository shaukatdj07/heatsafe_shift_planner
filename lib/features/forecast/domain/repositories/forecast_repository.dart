import '../../../sites/domain/entities/site.dart';
import '../entities/forecast_snapshot.dart';
import '../entities/hourly_forecast.dart';
import '../entities/weather_source.dart';

abstract interface class ForecastRepository {
  Future<ForecastSnapshot?> getCached({
    required String userId,
    required String siteId,
    required WeatherSource source,
  });

  Future<ForecastSnapshot> refreshFromApi(Site site);

  Future<ForecastSnapshot> saveManualHours({
    required Site site,
    required List<HourlyForecast> hours,
  });

  Future<void> clearManual(Site site);
}
