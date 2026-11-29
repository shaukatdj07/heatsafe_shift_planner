import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../forecast/domain/entities/hourly_forecast.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../entities/actual_input.dart';
import '../entities/condition_tolerance.dart';
import '../entities/hour_comparison.dart';

abstract final class ForecastActualEngine {
  static List<int> shiftHours(ShiftPlan plan) {
    final hours = <int>[];
    for (var hour = plan.startMinutes ~/ 60; hour * 60 < plan.endMinutes; hour++) {
      hours.add(hour * 60);
    }
    return hours;
  }

  static ComparisonResult compare({
    required ShiftPlan plan,
    required ForecastSnapshot? forecast,
    required Map<int, ActualInput> actuals,
    required ConditionTolerance tolerance,
  }) {
    final forecastByHour = <int, HourlyForecast>{};
    for (final hour in forecast?.hours ?? const <HourlyForecast>[]) {
      if (_sameDay(hour.time, plan.date)) {
        forecastByHour[hour.time.hour * 60] = hour;
      }
    }
    return ComparisonResult(
      hours: [
        for (final hourMinutes in shiftHours(plan))
          HourComparison(
            hourMinutes: hourMinutes,
            temperature: ValueComparison(
              forecast: forecastByHour[hourMinutes]?.temperature,
              actual: actuals[hourMinutes]?.temperature,
              tolerance: tolerance.temperature,
            ),
            humidity: ValueComparison(
              forecast: forecastByHour[hourMinutes]?.humidity,
              actual: actuals[hourMinutes]?.humidity,
              tolerance: tolerance.humidity,
            ),
            wind: ValueComparison(
              forecast: forecastByHour[hourMinutes]?.windSpeed,
              actual: actuals[hourMinutes]?.wind,
              tolerance: tolerance.wind,
            ),
          ),
      ],
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
