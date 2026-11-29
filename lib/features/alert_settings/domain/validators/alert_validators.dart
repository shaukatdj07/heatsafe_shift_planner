import '../entities/alert_profile.dart';

abstract final class AlertValidators {
  static const int maxPolicyNameLength = 60;
  static const int maxHydrationLength = 140;
  static const double minTemperature = -50;
  static const double maxTemperature = 60;
  static const double maxWindLimit = 400;
  static const int maxRestMinutes = 45;
  static const int maxTotalRestMinutes = 59;

  static double? parseNumber(String? value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  static int? parseMinutes(String? value) => int.tryParse((value ?? '').trim());

  static String? policyName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a policy name.';
    if (text.length > maxPolicyNameLength) {
      return 'Policy name must be $maxPolicyNameLength characters or fewer.';
    }
    return null;
  }

  static String? hydrationPrompt(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a hydration prompt.';
    if (text.length > maxHydrationLength) {
      return 'The prompt must be $maxHydrationLength characters or fewer.';
    }
    return null;
  }

  static String? temperatureValue(double value) {
    if (value < minTemperature || value > maxTemperature) {
      return 'Temperature must be between -50 and 60 \u00B0C.';
    }
    return null;
  }

  static String? humidityValue(double value) {
    if (value < 0 || value > 100) return 'Humidity must be between 0 and 100 %.';
    return null;
  }

  static String? windValue(double value) {
    if (value <= 0 || value > maxWindLimit) {
      return 'Wind limit must be above 0 and at most 400 km/h.';
    }
    return null;
  }

  static String? restValue(int value) {
    if (value < 0 || value > maxRestMinutes) {
      return 'Use a whole number of minutes from 0 to 45.';
    }
    return null;
  }

  static String? totalRest(int baseMinutes, int extraMinutes) {
    if (baseMinutes + extraMinutes > maxTotalRestMinutes) {
      return 'Rest per hour cannot reach 60 minutes in total. Reduce the base or the extra rest.';
    }
    return null;
  }

  static String? temperature(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a temperature.';
    final parsed = parseNumber(value);
    if (parsed == null) return 'Enter a number.';
    return temperatureValue(parsed);
  }

  static String? highTemperature(String? value, String? cautionValue) {
    final basic = temperature(value);
    if (basic != null) return basic;
    final high = parseNumber(value)!;
    final caution = parseNumber(cautionValue);
    if (caution != null && high <= caution) {
      return 'High caution must be above the caution temperature.';
    }
    return null;
  }

  static String? humidity(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a humidity.';
    final parsed = parseNumber(value);
    if (parsed == null) return 'Enter a number.';
    return humidityValue(parsed);
  }

  static String? windLimit(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a wind limit.';
    final parsed = parseNumber(value);
    if (parsed == null) return 'Enter a number.';
    return windValue(parsed);
  }

  static String? baseRest(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter the minutes of rest.';
    final parsed = parseMinutes(value);
    if (parsed == null) return 'Use a whole number of minutes.';
    return restValue(parsed);
  }

  static String? extraRest(String? value, {required int largestBaseMinutes}) {
    if ((value ?? '').trim().isEmpty) return 'Enter the extra minutes.';
    final parsed = parseMinutes(value);
    if (parsed == null) return 'Use a whole number of minutes.';
    return restValue(parsed) ?? totalRest(largestBaseMinutes, parsed);
  }

  static String? profile(AlertProfile profile) {
    final rules = profile.breakRules;
    final checks = <String?>[
      policyName(profile.policyName),
      temperatureValue(profile.temperatureCaution),
      temperatureValue(profile.temperatureHigh),
      profile.temperatureHigh <= profile.temperatureCaution
          ? 'High caution must be above the caution temperature.'
          : null,
      humidityValue(profile.humidityCaution),
      windValue(profile.windLimit),
      restValue(rules.lightMinutes),
      restValue(rules.moderateMinutes),
      restValue(rules.heavyMinutes),
      restValue(rules.cautionExtraMinutes),
      restValue(rules.highCautionExtraMinutes),
      totalRest(rules.largestBaseMinutes, rules.cautionExtraMinutes),
      totalRest(rules.largestBaseMinutes, rules.highCautionExtraMinutes),
      hydrationPrompt(profile.hydrationPrompt),
    ];
    for (final check in checks) {
      if (check != null) return check;
    }
    return null;
  }
}
