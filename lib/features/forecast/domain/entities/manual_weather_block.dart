import 'package:equatable/equatable.dart';

import 'hourly_forecast.dart';

class ManualWeatherBlock extends Equatable {
  const ManualWeatherBlock({
    required this.date,
    required this.startHour,
    required this.endHour,
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
  });

  final DateTime date;
  final int startHour;
  final int endHour;
  final double temperature;
  final double humidity;
  final double windSpeed;

  List<HourlyForecast> toHours() {
    return [
      for (var hour = startHour; hour < endHour; hour++)
        HourlyForecast(
          time: DateTime(date.year, date.month, date.day, hour),
          temperature: temperature,
          humidity: humidity,
          windSpeed: windSpeed,
        ),
    ];
  }

  @override
  List<Object?> get props => [
        date,
        startHour,
        endHour,
        temperature,
        humidity,
        windSpeed,
      ];
}
