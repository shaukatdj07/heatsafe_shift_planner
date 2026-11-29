import 'package:equatable/equatable.dart';

import '../../../../domain/entities/sync_status.dart';
import 'break_rules.dart';

class AlertProfile extends Equatable {
  const AlertProfile({
    required this.id,
    required this.userId,
    required this.policyName,
    required this.temperatureCaution,
    required this.temperatureHigh,
    required this.humidityCaution,
    required this.windLimit,
    required this.breakRules,
    required this.hydrationPrompt,
    required this.createdAt,
    required this.updatedAt,
    required this.syncStatus,
  });

  final String id;
  final String userId;
  final String policyName;
  final double temperatureCaution;
  final double temperatureHigh;
  final double humidityCaution;
  final double windLimit;
  final BreakRules breakRules;
  final String hydrationPrompt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  AlertProfile copyWith({
    String? policyName,
    double? temperatureCaution,
    double? temperatureHigh,
    double? humidityCaution,
    double? windLimit,
    BreakRules? breakRules,
    String? hydrationPrompt,
  }) {
    return AlertProfile(
      id: id,
      userId: userId,
      policyName: policyName ?? this.policyName,
      temperatureCaution: temperatureCaution ?? this.temperatureCaution,
      temperatureHigh: temperatureHigh ?? this.temperatureHigh,
      humidityCaution: humidityCaution ?? this.humidityCaution,
      windLimit: windLimit ?? this.windLimit,
      breakRules: breakRules ?? this.breakRules,
      hydrationPrompt: hydrationPrompt ?? this.hydrationPrompt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        policyName,
        temperatureCaution,
        temperatureHigh,
        humidityCaution,
        windLimit,
        breakRules,
        hydrationPrompt,
        createdAt,
        updatedAt,
        syncStatus,
      ];
}
