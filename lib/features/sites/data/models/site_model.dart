import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/site.dart';

class SiteModel {
  const SiteModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.updatedAt,
    required this.syncStatus,
    required this.isDeleted,
    this.timezone,
  });

  final String id;
  final String userId;
  final String name;
  final double latitude;
  final double longitude;
  final String? timezone;
  final int createdAt;
  final int updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;

  factory SiteModel.fromMap(Map<String, Object?> map) {
    return SiteModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      name: map['name']! as String,
      latitude: (map['latitude']! as num).toDouble(),
      longitude: (map['longitude']! as num).toDouble(),
      timezone: map['timezone'] as String?,
      createdAt: (map['created_at']! as num).toInt(),
      updatedAt: (map['updated_at']! as num).toInt(),
      syncStatus: SyncStatus.fromName(map['sync_status']! as String),
      isDeleted: (map['is_deleted']! as num).toInt() == 1,
    );
  }

  factory SiteModel.fromFirestore(Map<String, dynamic> data) {
    return SiteModel(
      id: data['id'] as String,
      userId: data['userId'] as String,
      name: data['name'] as String,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      timezone: data['timezone'] as String?,
      createdAt: (data['createdAt'] as num).toInt(),
      updatedAt: (data['updatedAt'] as num).toInt(),
      syncStatus: SyncStatus.synced,
      isDeleted: data['isDeleted'] as bool? ?? false,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  Map<String, Object?> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'isDeleted': isDeleted,
    };
  }

  SiteModel copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? timezone,
    int? updatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
  }) {
    return SiteModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezone: timezone ?? this.timezone,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Site toEntity() {
    return Site(
      id: id,
      userId: userId,
      name: name,
      latitude: latitude,
      longitude: longitude,
      timezone: timezone,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt),
      syncStatus: syncStatus,
    );
  }
}
