import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import 'hourly_forecast.dart';
import 'weather_source.dart';

class ForecastSnapshot extends Equatable {
  const ForecastSnapshot({
    required this.siteId,
    required this.source,
    required this.fetchedAt,
    required this.hours,
  });

  static const Duration staleAfter = Duration(hours: 24);

  final String siteId;
  final WeatherSource source;
  final DateTime fetchedAt;
  final List<HourlyForecast> hours;

  bool get isEmpty => hours.isEmpty;

  double? get maxTemperature => _reduce((hour) => hour.temperature, math.max);

  double? get minTemperature => _reduce((hour) => hour.temperature, math.min);

  double? get peakHumidity => _reduce((hour) => hour.humidity, math.max);

  double? get maxWindSpeed => _reduce((hour) => hour.windSpeed, math.max);

  bool isStale(DateTime now) =>
      source == WeatherSource.openMeteo &&
      now.difference(fetchedAt) > staleAfter;

  double? _reduce(
    double Function(HourlyForecast hour) pick,
    double Function(double a, double b) combine,
  ) {
    if (hours.isEmpty) return null;
    return hours.map(pick).reduce(combine);
  }

  @override
  List<Object?> get props => [siteId, source, fetchedAt, hours];
}
