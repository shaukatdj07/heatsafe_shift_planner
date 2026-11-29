import 'package:equatable/equatable.dart';

class HourlyForecast extends Equatable {
  const HourlyForecast({
    required this.time,
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    this.weatherCode,
  });

  final DateTime time;
  final double temperature;
  final double humidity;
  final double windSpeed;
  final int? weatherCode;

  @override
  List<Object?> get props => [time, temperature, humidity, windSpeed, weatherCode];
}
