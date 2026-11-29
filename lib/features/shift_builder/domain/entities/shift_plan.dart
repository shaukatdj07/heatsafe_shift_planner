import 'package:equatable/equatable.dart';

import '../../../../domain/entities/sync_status.dart';
import '../shift_time.dart';
import 'plan_status.dart';

class ShiftPlan extends Equatable {
  const ShiftPlan({
    required this.id,
    required this.userId,
    required this.siteId,
    required this.name,
    required this.date,
    required this.startMinutes,
    required this.endMinutes,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.syncStatus,
    this.crewNote,
    this.profileId,
    this.forecastFetchedAt,
  });

  final String id;
  final String userId;
  final String siteId;
  final String? profileId;
  final String name;
  final String? crewNote;
  final DateTime date;
  final int startMinutes;
  final int endMinutes;
  final PlanStatus status;
  final DateTime? forecastFetchedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  int get durationMinutes => endMinutes - startMinutes;

  String get timeRangeLabel =>
      '${ShiftTime.format(startMinutes)} to ${ShiftTime.format(endMinutes)}';

  ShiftPlan copyWith({
    String? name,
    String? crewNote,
    DateTime? date,
    int? startMinutes,
    int? endMinutes,
    DateTime? forecastFetchedAt,
    String? profileId,
    PlanStatus? status,
  }) {
    return ShiftPlan(
      id: id,
      userId: userId,
      siteId: siteId,
      profileId: profileId ?? this.profileId,
      name: name ?? this.name,
      crewNote: crewNote ?? this.crewNote,
      date: date ?? this.date,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      status: status ?? this.status,
      forecastFetchedAt: forecastFetchedAt ?? this.forecastFetchedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        siteId,
        profileId,
        name,
        crewNote,
        date,
        startMinutes,
        endMinutes,
        status,
        forecastFetchedAt,
        createdAt,
        updatedAt,
        syncStatus,
      ];
}
