import '../../../forecast/domain/entities/weather_source.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';

class BreakPlanArgs {
  const BreakPlanArgs({
    required this.plan,
    this.siteName,
    this.preferredSource = WeatherSource.openMeteo,
  });

  final ShiftPlan plan;
  final String? siteName;
  final WeatherSource preferredSource;
}
