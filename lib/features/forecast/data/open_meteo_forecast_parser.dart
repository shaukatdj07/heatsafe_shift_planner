import '../../../core/errors/failures.dart';
import '../domain/entities/hourly_forecast.dart';

abstract final class OpenMeteoForecastParser {
  static List<HourlyForecast> parse(Map<String, dynamic> json) {
    final hourly = json['hourly'];
    if (hourly is! Map<String, dynamic>) {
      throw const ServerFailure('The forecast response was incomplete.');
    }

    final times = _series(hourly, 'time');
    final temperatures = _series(hourly, 'temperature_2m');
    final humidities = _series(hourly, 'relative_humidity_2m');
    final winds = _series(hourly, 'wind_speed_10m');
    final codes = _series(hourly, 'weather_code');

    final length = times.length;
    final consistent = temperatures.length == length &&
        humidities.length == length &&
        winds.length == length &&
        codes.length == length;
    if (!consistent) {
      throw const ServerFailure('The forecast response was inconsistent.');
    }

    final result = <HourlyForecast>[];
    for (var i = 0; i < length; i++) {
      final rawTime = times[i];
      final temperature = temperatures[i];
      final humidity = humidities[i];
      final wind = winds[i];
      final code = codes[i];
      final time = rawTime is String ? DateTime.tryParse(rawTime) : null;
      if (time == null || temperature is! num || humidity is! num || wind is! num) {
        continue;
      }
      result.add(
        HourlyForecast(
          time: time,
          temperature: temperature.toDouble(),
          humidity: humidity.toDouble(),
          windSpeed: wind.toDouble(),
          weatherCode: code is num ? code.toInt() : null,
        ),
      );
    }
    return result;
  }

  static List<dynamic> _series(Map<String, dynamic> hourly, String key) {
    final value = hourly[key];
    if (value is! List) {
      throw const ServerFailure('The forecast response was incomplete.');
    }
    return value;
  }
}
