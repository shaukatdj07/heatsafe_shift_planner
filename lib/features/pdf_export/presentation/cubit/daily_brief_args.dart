import '../../../shift_builder/domain/entities/shift_plan.dart';

class DailyBriefArgs {
  const DailyBriefArgs({required this.plan, this.siteName});

  final ShiftPlan plan;
  final String? siteName;
}
