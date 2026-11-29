import 'package:equatable/equatable.dart';

import 'risk_level.dart';

class HourRisk extends Equatable {
  const HourRisk({
    required this.hour,
    required this.level,
    required this.reasons,
    required this.hasData,
  });

  final DateTime hour;
  final RiskLevel level;
  final List<String> reasons;
  final bool hasData;

  bool get isFlagged => hasData && level != RiskLevel.normal;

  @override
  List<Object?> get props => [hour, level, reasons, hasData];
}
