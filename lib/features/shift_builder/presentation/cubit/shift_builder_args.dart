import '../../../forecast/domain/entities/weather_source.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/shift_plan.dart';

class ShiftBuilderArgs {
  const ShiftBuilderArgs({
    required this.site,
    this.plan,
    this.preferredSource = WeatherSource.openMeteo,
  });

  final Site site;
  final ShiftPlan? plan;
  final WeatherSource preferredSource;
}
