import 'package:equatable/equatable.dart';

class ActualInput extends Equatable {
  const ActualInput({
    required this.hourMinutes,
    this.temperature,
    this.humidity,
    this.wind,
  });

  final int hourMinutes;
  final double? temperature;
  final double? humidity;
  final double? wind;

  bool get isEmpty => temperature == null && humidity == null && wind == null;

  @override
  List<Object?> get props => [hourMinutes, temperature, humidity, wind];
}
