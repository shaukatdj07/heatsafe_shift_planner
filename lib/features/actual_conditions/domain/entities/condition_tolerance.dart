import 'package:equatable/equatable.dart';

class ConditionTolerance extends Equatable {
  const ConditionTolerance({
    required this.temperature,
    required this.humidity,
    required this.wind,
  });

  static const ConditionTolerance defaults = ConditionTolerance(
    temperature: 2,
    humidity: 10,
    wind: 5,
  );

  final double temperature;
  final double humidity;
  final double wind;

  @override
  List<Object?> get props => [temperature, humidity, wind];
}
