import 'package:equatable/equatable.dart';

import '../../../shift_builder/domain/entities/shift_plan.dart';

class PlanGroup extends Equatable {
  const PlanGroup({
    required this.siteId,
    required this.siteName,
    required this.isKnownSite,
    required this.plans,
  });

  final String siteId;
  final String siteName;
  final bool isKnownSite;
  final List<ShiftPlan> plans;

  @override
  List<Object?> get props => [siteId, siteName, isKnownSite, plans];
}
