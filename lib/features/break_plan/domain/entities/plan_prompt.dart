import 'package:equatable/equatable.dart';

import 'risk_level.dart';

class PlanPrompt extends Equatable {
  const PlanPrompt({
    required this.timeMinutes,
    required this.level,
    required this.text,
  });

  final int timeMinutes;
  final RiskLevel level;
  final String text;

  @override
  List<Object?> get props => [timeMinutes, level, text];
}
