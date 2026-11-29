import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/engine/forecast_actual_engine.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/entities/actual_input.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/entities/condition_tolerance.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/forecast_snapshot.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/hourly_forecast.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/weather_source.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/plan_status.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/shift_plan.dart';

ShiftPlan _plan({int start = 420, int end = 600}) {
  return ShiftPlan(
    id: 'plan',
    userId: 'user',
    siteId: 'site',
    name: 'Shift',
    date: DateTime(2026, 11, 10),
    startMinutes: start,
    endMinutes: end,
    status: PlanStatus.draft,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
    syncStatus: SyncStatus.synced,
  );
}

ForecastSnapshot _forecast() {
  return ForecastSnapshot(
    siteId: 'site',
    source: WeatherSource.openMeteo,
    fetchedAt: DateTime(2026, 11, 10, 6),
    hours: [
      HourlyForecast(
        time: DateTime(2026, 11, 10, 7),
        temperature: 28,
        humidity: 45,
        windSpeed: 8,
      ),
      HourlyForecast(
        time: DateTime(2026, 11, 10, 8),
        temperature: 30,
        humidity: 40,
        windSpeed: 10,
      ),
      HourlyForecast(
        time: DateTime(2026, 11, 11, 7),
        temperature: 99,
        humidity: 99,
        windSpeed: 99,
      ),
    ],
  );
}

void main() {
  const tolerance = ConditionTolerance(temperature: 2, humidity: 10, wind: 5);

  group('shiftHours', () {
    test('lists each hour a shift touches', () {
      expect(ForecastActualEngine.shiftHours(_plan()), [420, 480, 540]);
    });

    test('includes the last partial hour', () {
      expect(
        ForecastActualEngine.shiftHours(_plan(start: 450, end: 570)),
        [420, 480, 540],
      );
    });
  });

  group('compare', () {
    test('difference is actual minus forecast', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: _forecast(),
        actuals: const {420: ActualInput(hourMinutes: 420, temperature: 31)},
        tolerance: tolerance,
      );
      final first = result.hours.first;
      expect(first.temperature.difference, 3);
      expect(first.temperature.exceedsTolerance, isTrue);
      expect(first.exceedsTolerance, isTrue);
      expect(result.exceedingHours, 1);
    });

    test('a difference equal to the tolerance is not flagged', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: _forecast(),
        actuals: const {420: ActualInput(hourMinutes: 420, temperature: 30)},
        tolerance: tolerance,
      );
      expect(result.hours.first.temperature.difference, 2);
      expect(result.hours.first.temperature.exceedsTolerance, isFalse);
    });

    test('negative differences use the absolute value', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: _forecast(),
        actuals: const {480: ActualInput(hourMinutes: 480, humidity: 25)},
        tolerance: tolerance,
      );
      expect(result.hours[1].humidity.difference, -15);
      expect(result.hours[1].humidity.exceedsTolerance, isTrue);
    });

    test('ignores forecast hours from other days', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: _forecast(),
        actuals: const {},
        tolerance: tolerance,
      );
      expect(result.hours.first.temperature.forecast, 28);
    });

    test('hours without a forecast have no difference', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: _forecast(),
        actuals: const {540: ActualInput(hourMinutes: 540, temperature: 40)},
        tolerance: tolerance,
      );
      final last = result.hours.last;
      expect(last.hasForecast, isFalse);
      expect(last.temperature.difference, isNull);
      expect(last.exceedsTolerance, isFalse);
    });

    test('works without any forecast', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: null,
        actuals: const {420: ActualInput(hourMinutes: 420, temperature: 31)},
        tolerance: tolerance,
      );
      expect(result.hasForecast, isFalse);
      expect(result.recordedHours, 1);
      expect(result.exceedingHours, 0);
    });

    test('counts recorded and exceeding hours', () {
      final result = ForecastActualEngine.compare(
        plan: _plan(),
        forecast: _forecast(),
        actuals: const {
          420: ActualInput(hourMinutes: 420, temperature: 28, wind: 20),
          480: ActualInput(hourMinutes: 480, temperature: 30),
        },
        tolerance: tolerance,
      );
      expect(result.recordedHours, 2);
      expect(result.exceedingHours, 1);
      expect(result.hours.first.wind.exceedsTolerance, isTrue);
    });
  });
}
