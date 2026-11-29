import 'package:equatable/equatable.dart';

import '../../../../domain/entities/sync_status.dart';

class Site extends Equatable {
  const Site({
    required this.id,
    required this.userId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.updatedAt,
    required this.syncStatus,
    this.timezone,
  });

  final String id;
  final String userId;
  final String name;
  final double latitude;
  final double longitude;
  final String? timezone;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  Site copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? timezone,
  }) {
    return Site(
      id: id,
      userId: userId,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezone: timezone ?? this.timezone,
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        latitude,
        longitude,
        timezone,
        createdAt,
        updatedAt,
        syncStatus,
      ];
}
