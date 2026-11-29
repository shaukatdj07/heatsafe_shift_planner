import 'package:equatable/equatable.dart';

class ValueComparison extends Equatable {
  const ValueComparison({
    required this.tolerance,
    this.forecast,
    this.actual,
  });

  static const double _epsilon = 1e-9;

  final double tolerance;
  final double? forecast;
  final double? actual;

  double? get difference {
    final forecastValue = forecast;
    final actualValue = actual;
    if (forecastValue == null || actualValue == null) return null;
    return actualValue - forecastValue;
  }

  bool get exceedsTolerance {
    final value = difference;
    return value != null && value.abs() - tolerance > _epsilon;
  }

  @override
  List<Object?> get props => [tolerance, forecast, actual];
}

class HourComparison extends Equatable {
  const HourComparison({
    required this.hourMinutes,
    required this.temperature,
    required this.humidity,
    required this.wind,
  });

  final int hourMinutes;
  final ValueComparison temperature;
  final ValueComparison humidity;
  final ValueComparison wind;

  List<ValueComparison> get values => [temperature, humidity, wind];

  bool get hasActual => values.any((value) => value.actual != null);

  bool get hasForecast => values.any((value) => value.forecast != null);

  bool get exceedsTolerance => values.any((value) => value.exceedsTolerance);

  @override
  List<Object?> get props => [hourMinutes, temperature, humidity, wind];
}

class ComparisonResult extends Equatable {
  const ComparisonResult({required this.hours});

  final List<HourComparison> hours;

  int get recordedHours => hours.where((hour) => hour.hasActual).length;

  int get exceedingHours => hours.where((hour) => hour.exceedsTolerance).length;

  bool get hasForecast => hours.any((hour) => hour.hasForecast);

  @override
  List<Object?> get props => [hours];
}
