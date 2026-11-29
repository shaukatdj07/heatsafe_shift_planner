import '../../forecast/domain/entities/forecast_snapshot.dart';

abstract final class ForecastCoverage {
  static List<DateTime> missingHours({
    required ForecastSnapshot snapshot,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
  }) {
    if (endMinutes <= startMinutes) return const [];
    final available = snapshot.hours.map((hour) => hour.time).toSet();
    final firstHour = startMinutes ~/ 60;
    final lastHour = (endMinutes - 1) ~/ 60;
    return [
      for (var hour = firstHour; hour <= lastHour; hour++)
        if (!available.contains(DateTime(date.year, date.month, date.day, hour)))
          DateTime(date.year, date.month, date.day, hour),
    ];
  }
}
