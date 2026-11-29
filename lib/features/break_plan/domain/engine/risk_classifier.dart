import '../../../../core/utils/number_text.dart';
import '../../../alert_settings/domain/entities/alert_profile.dart';
import '../../../forecast/domain/entities/hourly_forecast.dart';
import '../entities/hour_risk.dart';
import '../entities/risk_level.dart';

abstract final class RiskClassifier {
  static HourRisk classify(HourlyForecast hour, AlertProfile profile) {
    var level = RiskLevel.normal;
    final reasons = <String>[];

    void raise(RiskLevel candidate, String reason) {
      reasons.add(reason);
      level = RiskLevel.highest(level, candidate);
    }

    final temperature = hour.temperature;
    if (temperature >= profile.temperatureHigh) {
      raise(
        RiskLevel.highCaution,
        'Temperature ${_value(temperature)} \u00B0C is at or above the high caution level of ${_value(profile.temperatureHigh)} \u00B0C',
      );
    } else if (temperature >= profile.temperatureCaution) {
      raise(
        RiskLevel.caution,
        'Temperature ${_value(temperature)} \u00B0C is at or above the caution level of ${_value(profile.temperatureCaution)} \u00B0C',
      );
    }
    if (hour.humidity >= profile.humidityCaution) {
      raise(
        RiskLevel.caution,
        'Humidity ${_value(hour.humidity)} % is at or above the caution level of ${_value(profile.humidityCaution)} %',
      );
    }
    if (hour.windSpeed >= profile.windLimit) {
      raise(
        RiskLevel.caution,
        'Wind ${_value(hour.windSpeed)} km/h is at or above the limit of ${_value(profile.windLimit)} km/h',
      );
    }

    return HourRisk(
      hour: hour.time,
      level: level,
      reasons: reasons,
      hasData: true,
    );
  }

  static String _value(double value) =>
      NumberText.compact(double.parse(value.toStringAsFixed(1)));
}
