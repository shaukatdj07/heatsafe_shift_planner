import 'package:equatable/equatable.dart';

import '../../../forecast/domain/validators/weather_validators.dart';
import '../../domain/entities/actual_input.dart';
import '../../domain/validators/actual_validators.dart';

enum ActualField { temperature, humidity, wind }

class HourDraft extends Equatable {
  const HourDraft({
    required this.hourMinutes,
    this.temperature = '',
    this.humidity = '',
    this.wind = '',
  });

  final int hourMinutes;
  final String temperature;
  final String humidity;
  final String wind;

  HourDraft withField(ActualField field, String value) {
    return HourDraft(
      hourMinutes: hourMinutes,
      temperature: field == ActualField.temperature ? value : temperature,
      humidity: field == ActualField.humidity ? value : humidity,
      wind: field == ActualField.wind ? value : wind,
    );
  }

  bool get isValid =>
      ActualValidators.temperatureField(temperature) == null &&
      ActualValidators.humidityField(humidity) == null &&
      ActualValidators.windField(wind) == null;

  ActualInput toInput() {
    return ActualInput(
      hourMinutes: hourMinutes,
      temperature: WeatherValidators.parseNumber(temperature),
      humidity: WeatherValidators.parseNumber(humidity),
      wind: WeatherValidators.parseNumber(wind),
    );
  }

  @override
  List<Object?> get props => [hourMinutes, temperature, humidity, wind];
}
