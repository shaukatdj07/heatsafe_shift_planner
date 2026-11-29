abstract final class WeatherValidators {
  static const double minTemperature = -50;
  static const double maxTemperature = 60;
  static const double maxWindSpeed = 400;

  static double? parseNumber(String? value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  static int? parseHour(String? value) => int.tryParse((value ?? '').trim());

  static String? temperature(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a temperature.';
    final parsed = parseNumber(value);
    if (parsed == null) return 'Temperature must be a number.';
    if (parsed < minTemperature || parsed > maxTemperature) {
      return 'Temperature must be between -50 and 60 \u00B0C.';
    }
    return null;
  }

  static String? humidity(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a humidity.';
    final parsed = parseNumber(value);
    if (parsed == null) return 'Humidity must be a number.';
    if (parsed < 0 || parsed > 100) return 'Humidity must be between 0 and 100 %.';
    return null;
  }

  static String? windSpeed(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a wind speed.';
    final parsed = parseNumber(value);
    if (parsed == null) return 'Wind speed must be a number.';
    if (parsed < 0 || parsed > maxWindSpeed) {
      return 'Wind speed must be between 0 and 400 km/h.';
    }
    return null;
  }

  static String? startHour(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a start hour.';
    final parsed = parseHour(value);
    if (parsed == null) return 'Use a whole number.';
    if (parsed < 0 || parsed > 23) return 'Start hour must be 0 to 23.';
    return null;
  }

  static String? endHour(String? value, String? startValue) {
    if ((value ?? '').trim().isEmpty) return 'Enter an end hour.';
    final parsed = parseHour(value);
    if (parsed == null) return 'Use a whole number.';
    if (parsed < 1 || parsed > 24) return 'End hour must be 1 to 24.';
    final start = parseHour(startValue);
    if (start != null && parsed <= start) {
      return 'End hour must be after the start hour.';
    }
    return null;
  }
}
