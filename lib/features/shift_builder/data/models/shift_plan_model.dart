import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/plan_status.dart';
import '../../domain/entities/shift_plan.dart';
import '../../domain/shift_time.dart';

class ShiftPlanModel {
  const ShiftPlanModel({
    required this.id,
    required this.userId,
    required this.siteId,
    required this.name,
    required this.planDate,
    required this.startMinutes,
    required this.endMinutes,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.syncStatus,
    required this.isDeleted,
    this.profileId,
    this.crewNote,
    this.forecastFetchedAt,
  });

  final String id;
  final String userId;
  final String siteId;
  final String? profileId;
  final String name;
  final String? crewNote;
  final DateTime planDate;
  final int startMinutes;
  final int endMinutes;
  final PlanStatus status;
  final int? forecastFetchedAt;
  final int createdAt;
  final int updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;

  factory ShiftPlanModel.fromMap(Map<String, Object?> map) {
    return ShiftPlanModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      siteId: map['site_id']! as String,
      profileId: map['profile_id'] as String?,
      name: map['name']! as String,
      crewNote: map['crew_note'] as String?,
      planDate: DateTime.parse(map['plan_date']! as String),
      startMinutes: ShiftTime.parse(map['start_time']! as String) ?? 0,
      endMinutes: ShiftTime.parse(map['end_time']! as String) ?? 0,
      status: PlanStatus.fromStorage(map['status']! as String),
      forecastFetchedAt: (map['forecast_fetched_at'] as num?)?.toInt(),
      createdAt: (map['created_at']! as num).toInt(),
      updatedAt: (map['updated_at']! as num).toInt(),
      syncStatus: SyncStatus.fromName(map['sync_status']! as String),
      isDeleted: (map['is_deleted']! as num).toInt() == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'site_id': siteId,
      'profile_id': profileId,
      'name': name,
      'crew_note': crewNote,
      'plan_date': ShiftTime.dateKey(planDate),
      'start_time': ShiftTime.format(startMinutes),
      'end_time': ShiftTime.format(endMinutes),
      'status': status.storageName,
      'forecast_fetched_at': forecastFetchedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  ShiftPlanModel copyWith({
    String? name,
    String? crewNote,
    bool clearCrewNote = false,
    DateTime? planDate,
    int? startMinutes,
    int? endMinutes,
    int? forecastFetchedAt,
    String? profileId,
    bool clearProfileId = false,
    PlanStatus? status,
    bool? isDeleted,
    int? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return ShiftPlanModel(
      id: id,
      userId: userId,
      siteId: siteId,
      profileId: clearProfileId ? null : (profileId ?? this.profileId),
      name: name ?? this.name,
      crewNote: clearCrewNote ? null : (crewNote ?? this.crewNote),
      planDate: planDate ?? this.planDate,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      status: status ?? this.status,
      forecastFetchedAt: forecastFetchedAt ?? this.forecastFetchedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  ShiftPlan toEntity() {
    return ShiftPlan(
      id: id,
      userId: userId,
      siteId: siteId,
      profileId: profileId,
      name: name,
      crewNote: crewNote,
      date: planDate,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      status: status,
      forecastFetchedAt: forecastFetchedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(forecastFetchedAt!),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt),
      syncStatus: syncStatus,
    );
  }
}
