import '../../../shift_builder/domain/entities/shift_plan.dart';

class ActualConditionsArgs {
  const ActualConditionsArgs({required this.plan, this.siteName});

  final ShiftPlan plan;
  final String? siteName;
}
