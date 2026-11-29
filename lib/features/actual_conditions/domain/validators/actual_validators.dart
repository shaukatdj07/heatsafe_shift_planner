import '../../../forecast/domain/validators/weather_validators.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../entities/actual_input.dart';

abstract final class ActualValidators {
  static const double maxTemperatureTolerance = 20;
  static const double maxHumidityTolerance = 50;
  static const double maxWindTolerance = 100;

  static bool _isBlank(String? value) => (value ?? '').trim().isEmpty;

  static String? temperatureField(String? value) =>
      _isBlank(value) ? null : WeatherValidators.temperature(value);

  static String? humidityField(String? value) =>
      _isBlank(value) ? null : WeatherValidators.humidity(value);

  static String? windField(String? value) =>
      _isBlank(value) ? null : WeatherValidators.windSpeed(value);

  static String? input(ActualInput input) {
    final hour = ShiftTime.format(input.hourMinutes);
    final temperature = input.temperature;
    if (temperature != null &&
        (!temperature.isFinite ||
            temperature < WeatherValidators.minTemperature ||
            temperature > WeatherValidators.maxTemperature)) {
      return 'Temperature at $hour must be between -50 and 60 \u00B0C.';
    }
    final humidity = input.humidity;
    if (humidity != null && (!humidity.isFinite || humidity < 0 || humidity > 100)) {
      return 'Humidity at $hour must be between 0 and 100 %.';
    }
    final wind = input.wind;
    if (wind != null &&
        (!wind.isFinite || wind < 0 || wind > WeatherValidators.maxWindSpeed)) {
      return 'Wind speed at $hour must be between 0 and 400 km/h.';
    }
    return null;
  }

  static String? temperatureTolerance(String? value) =>
      _tolerance(value, maxTemperatureTolerance, '\u00B0C');

  static String? humidityTolerance(String? value) =>
      _tolerance(value, maxHumidityTolerance, '%');

  static String? windTolerance(String? value) =>
      _tolerance(value, maxWindTolerance, 'km/h');

  static String? _tolerance(String? value, double max, String unit) {
    if (_isBlank(value)) return 'Enter a tolerance.';
    final parsed = WeatherValidators.parseNumber(value);
    if (parsed == null) return 'Tolerance must be a number.';
    if (parsed <= 0 || parsed > max) {
      return 'Tolerance must be above 0 and at most ${max.toInt()} $unit.';
    }
    return null;
  }
}
