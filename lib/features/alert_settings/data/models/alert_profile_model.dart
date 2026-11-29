import 'dart:convert';

import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/alert_defaults.dart';
import '../../domain/entities/alert_profile.dart';
import '../../domain/entities/break_rules.dart';

class AlertProfileModel {
  const AlertProfileModel({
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
    required this.isDeleted,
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
  final int createdAt;
  final int updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;

  factory AlertProfileModel.fromMap(Map<String, Object?> map) {
    final decoded = _decodeRules(map['break_rules_json'] as String?);
    return AlertProfileModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      policyName: map['policy_name']! as String,
      temperatureCaution: (map['temp_caution']! as num).toDouble(),
      temperatureHigh: (map['temp_high']! as num).toDouble(),
      humidityCaution: (map['humidity_caution']! as num).toDouble(),
      windLimit: (map['wind_limit']! as num).toDouble(),
      breakRules: decoded.rules,
      hydrationPrompt: decoded.hydrationPrompt,
      createdAt: (map['created_at']! as num).toInt(),
      updatedAt: (map['updated_at']! as num).toInt(),
      syncStatus: SyncStatus.fromName(map['sync_status']! as String),
      isDeleted: (map['is_deleted']! as num).toInt() == 1,
    );
  }

  factory AlertProfileModel.fromFirestore(Map<String, dynamic> data) {
    final rules = Map<String, dynamic>.from(data['breakRules'] as Map);
    int read(String key) => (rules[key] as num).toInt();
    return AlertProfileModel(
      id: data['id'] as String,
      userId: data['userId'] as String,
      policyName: data['policyName'] as String,
      temperatureCaution: (data['temperatureCaution'] as num).toDouble(),
      temperatureHigh: (data['temperatureHigh'] as num).toDouble(),
      humidityCaution: (data['humidityCaution'] as num).toDouble(),
      windLimit: (data['windLimit'] as num).toDouble(),
      breakRules: BreakRules(
        lightMinutes: read('light'),
        moderateMinutes: read('moderate'),
        heavyMinutes: read('heavy'),
        cautionExtraMinutes: read('cautionExtra'),
        highCautionExtraMinutes: read('highCautionExtra'),
      ),
      hydrationPrompt: data['hydrationPrompt'] as String,
      createdAt: (data['createdAt'] as num).toInt(),
      updatedAt: (data['updatedAt'] as num).toInt(),
      syncStatus: SyncStatus.synced,
      isDeleted: data['isDeleted'] as bool? ?? false,
    );
  }

  Map<String, Object?> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'policyName': policyName,
      'temperatureCaution': temperatureCaution,
      'temperatureHigh': temperatureHigh,
      'humidityCaution': humidityCaution,
      'windLimit': windLimit,
      'breakRules': {
        'light': breakRules.lightMinutes,
        'moderate': breakRules.moderateMinutes,
        'heavy': breakRules.heavyMinutes,
        'cautionExtra': breakRules.cautionExtraMinutes,
        'highCautionExtra': breakRules.highCautionExtraMinutes,
      },
      'hydrationPrompt': hydrationPrompt,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'isDeleted': isDeleted,
    };
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'policy_name': policyName,
      'temp_caution': temperatureCaution,
      'temp_high': temperatureHigh,
      'humidity_caution': humidityCaution,
      'wind_limit': windLimit,
      'break_rules_json': encodeRules(breakRules, hydrationPrompt),
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  static String encodeRules(BreakRules rules, String hydrationPrompt) {
    return jsonEncode({
      'light': rules.lightMinutes,
      'moderate': rules.moderateMinutes,
      'heavy': rules.heavyMinutes,
      'cautionExtra': rules.cautionExtraMinutes,
      'highCautionExtra': rules.highCautionExtraMinutes,
      'hydrationPrompt': hydrationPrompt,
    });
  }

  static ({BreakRules rules, String hydrationPrompt}) _decodeRules(String? json) {
    const defaults = AlertDefaults.breakRules;
    if (json == null) {
      return (rules: defaults, hydrationPrompt: AlertDefaults.hydrationPrompt);
    }
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      int read(String key, int fallback) => (map[key] as num?)?.toInt() ?? fallback;
      final prompt = map['hydrationPrompt'];
      return (
        rules: BreakRules(
          lightMinutes: read('light', defaults.lightMinutes),
          moderateMinutes: read('moderate', defaults.moderateMinutes),
          heavyMinutes: read('heavy', defaults.heavyMinutes),
          cautionExtraMinutes: read('cautionExtra', defaults.cautionExtraMinutes),
          highCautionExtraMinutes:
              read('highCautionExtra', defaults.highCautionExtraMinutes),
        ),
        hydrationPrompt:
            prompt is String && prompt.trim().isNotEmpty
                ? prompt
                : AlertDefaults.hydrationPrompt,
      );
    } on FormatException {
      return (rules: defaults, hydrationPrompt: AlertDefaults.hydrationPrompt);
    } on TypeError {
      return (rules: defaults, hydrationPrompt: AlertDefaults.hydrationPrompt);
    }
  }

  AlertProfileModel copyWith({
    String? policyName,
    double? temperatureCaution,
    double? temperatureHigh,
    double? humidityCaution,
    double? windLimit,
    BreakRules? breakRules,
    String? hydrationPrompt,
    int? updatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
  }) {
    return AlertProfileModel(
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
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  AlertProfile toEntity() {
    return AlertProfile(
      id: id,
      userId: userId,
      policyName: policyName,
      temperatureCaution: temperatureCaution,
      temperatureHigh: temperatureHigh,
      humidityCaution: humidityCaution,
      windLimit: windLimit,
      breakRules: breakRules,
      hydrationPrompt: hydrationPrompt,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt),
      syncStatus: syncStatus,
    );
  }
}
