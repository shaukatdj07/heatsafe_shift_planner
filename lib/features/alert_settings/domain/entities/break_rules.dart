import 'package:equatable/equatable.dart';

import '../../../task_planner/domain/entities/effort_level.dart';

class BreakRules extends Equatable {
  const BreakRules({
    required this.lightMinutes,
    required this.moderateMinutes,
    required this.heavyMinutes,
    required this.cautionExtraMinutes,
    required this.highCautionExtraMinutes,
  });

  final int lightMinutes;
  final int moderateMinutes;
  final int heavyMinutes;
  final int cautionExtraMinutes;
  final int highCautionExtraMinutes;

  int baseFor(EffortLevel effort) {
    switch (effort) {
      case EffortLevel.light:
        return lightMinutes;
      case EffortLevel.moderate:
        return moderateMinutes;
      case EffortLevel.heavy:
        return heavyMinutes;
    }
  }

  int get largestBaseMinutes {
    var largest = lightMinutes;
    if (moderateMinutes > largest) largest = moderateMinutes;
    if (heavyMinutes > largest) largest = heavyMinutes;
    return largest;
  }

  BreakRules copyWith({
    int? lightMinutes,
    int? moderateMinutes,
    int? heavyMinutes,
    int? cautionExtraMinutes,
    int? highCautionExtraMinutes,
  }) {
    return BreakRules(
      lightMinutes: lightMinutes ?? this.lightMinutes,
      moderateMinutes: moderateMinutes ?? this.moderateMinutes,
      heavyMinutes: heavyMinutes ?? this.heavyMinutes,
      cautionExtraMinutes: cautionExtraMinutes ?? this.cautionExtraMinutes,
      highCautionExtraMinutes:
          highCautionExtraMinutes ?? this.highCautionExtraMinutes,
    );
  }

  @override
  List<Object?> get props => [
        lightMinutes,
        moderateMinutes,
        heavyMinutes,
        cautionExtraMinutes,
        highCautionExtraMinutes,
      ];
}
